# frozen_string_literal: true

require "spec_helper"
require "tmpdir"

RSpec.describe Rawfeed::Translate do
  around do |example|
    Dir.mktmpdir("rawfeed-translate") do |dir|
      Dir.chdir(dir) do
        example.run
      rescue SystemExit => e
        raise "unexpected exit #{e.status}" # an exit outside raise_error would stop RSpec silently
      end
    end
  end

  def write(path, text)
    FileUtils.mkdir_p(File.dirname(path))
    File.write(path, text)
  end

  # The source file sent to the AI.
  def source_of(message)
    message[/<<<SOURCE\n(.*)\nSOURCE>>>/m, 1]
  end

  def reply(text)
    "Here you go.\n<<<RAWFEED_TRANSLATION\n#{text}\nRAWFEED_TRANSLATION>>>\n"
  end

  # A fake translator: English words to Portuguese, the rest untouched.
  WORDS = { "Programming in Ruby" => "Programação em Ruby", "Hello" => "Olá", "Contact" => "Contato",
            "/contact/" => "/contáto/", "Welcome" => "Bem-vindo", "Home" => "Início" }.freeze

  def portuguese(message)
    WORDS.reduce(source_of(message)) { |text, (en, pt)| text.gsub(en, pt) }
  end

  let(:calls) { [] }

  before do
    allow($stdout).to receive(:puts)
    allow($stdout).to receive(:print)
    allow(Rawfeed::AI::Agents).to receive(:available?).and_return(true)
    allow(Rawfeed::AI::Agents).to receive(:call) do |name, instructions:, message:, model:|
      calls << { name: name, instructions: instructions, message: message, model: model }
      reply(portuguese(message))
    end

    write("_data/generic.yml", "layout:\n  language:\n    default: \"en-US\"\n    available: [\"en-us\", \"pt-br\"]\n")
    write("_posts/2025-01-02-programming-in-ruby.md",
          "---\nlayout: blog/post\ntitle: \"Programming in Ruby\"\ndate: 2025-01-02 10:00:00 -0300\ntags: [ruby]\n---\n\nHello.\n\n```ruby\nputs 1\n```\n")
    write("_pages/contact.md", "---\nlayout: contact\ntitle: \"Contact\"\norder: 3\npermalink: /contact/\n---\n\nHello {{ site.title }}.\n")
    write("index.md", "---\nlayout: home\npermalink: /\n---\n\nWelcome Home.\n")
    write("_data/screen/navbar.yml", "navbar:\n  title: \"Home\" # shown\n  width: 860\n  items: [\"Hello\", \"Contact\"]\n")
  end

  def run(*args)
    described_class.run(args)
  end

  it "translates posts, pages and data, with addresses without accents" do
    run("--with", "claude", "--yes")
    post = "_posts/pt-br/2025-01-02-programacao-em-ruby.md"
    expect(File).to exist(post)
    expect(File.read(post)).to include('title: "Programação em Ruby"', "Olá.", 'ref: "programming-in-ruby"', "rawfeed_source:")
    page = File.read("_pages/pt-br/contato.md")
    expect(page).to include('permalink: "/contato/"', 'ref: "contact"', "Olá {{ site.title }}.")
    expect(File.read("_pages/pt-br/index.md")).to include('permalink: "/"', "Bem-vindo Início.")
    expect(File.read("_data/screen/pt-br/navbar.yml")).to start_with("# rawfeed_source: ").and include('title: "Início"')
  end

  it "adds a ref to the source and leaves the rest of it untouched" do
    before = File.read("_pages/contact.md")
    run("--with", "claude", "--yes", "--only", "pages")
    expect(File.read("_pages/contact.md")).to eq(before.sub("permalink: /contact/\n", "permalink: /contact/\nref: \"contact\"\n"))
  end

  it "sends the skill as instructions, the target language and the model" do
    run("--with", "codex", "--yes", "--only", "posts", "--model", "gpt-x")
    call = calls.first
    expect(call[:name]).to eq("codex")
    expect(call[:model]).to eq("gpt-x")
    expect(call[:instructions]).to include("RAWFEED_TRANSLATION")
    expect(call[:instructions]).not_to include("name: rawfeed-translate")
    expect(call[:message]).to include("into Português (Brasil) (pt-br)", "<<<SOURCE")
  end

  it "keeps the source slug when the translated title has no ASCII letters" do
    allow(Rawfeed::AI::Agents).to receive(:call) { |*, message:, **| reply(source_of(message).sub("Programming in Ruby", "Rubyプログラミング")) }
    run("--with", "claude", "--yes", "--only", "posts")
    expect(File).to exist("_posts/pt-br/2025-01-02-rubyプログラミング.md").or exist("_posts/pt-br/2025-01-02-ruby.md")
  end

  it "uses the source slug when nothing is left of the title" do
    allow(Rawfeed::AI::Agents).to receive(:call) { |*, message:, **| reply(source_of(message).sub("Programming in Ruby", "プログラミング")) }
    run("--with", "claude", "--yes", "--only", "posts")
    expect(File).to exist("_posts/pt-br/2025-01-02-programming-in-ruby.md")
  end

  it "replaces the untranslated copy made by lang:add" do
    write("_pages/pt-br/contact.md", File.read("_pages/contact.md"))
    run("--with", "claude", "--yes", "--only", "pages")
    expect(File).not_to exist("_pages/pt-br/contact.md")
    expect(File).to exist("_pages/pt-br/contato.md")
  end

  it "skips translations made by hand and up-to-date ones" do
    write("_posts/pt-br/2025-01-02-minha.md", "---\ntitle: Minha\nref: programming-in-ruby\n---\nTexto meu.\n")
    write("_posts/2025-01-02-programming-in-ruby.md", File.read("_posts/2025-01-02-programming-in-ruby.md").sub("tags:", "ref: programming-in-ruby\ntags:"))
    run("--with", "claude", "--yes", "--only", "posts")
    expect(calls).to be_empty
    expect(File.read("_posts/pt-br/2025-01-02-minha.md")).to include("Texto meu.")
  end

  it "retranslates an outdated file only with --update" do
    run("--with", "claude", "--yes", "--only", "posts")
    File.write("_posts/2025-01-02-programming-in-ruby.md", File.read("_posts/2025-01-02-programming-in-ruby.md").sub("Hello.", "Hello again."))
    calls.clear
    run("--with", "claude", "--yes", "--only", "posts")
    expect(calls).to be_empty
    run("--with", "claude", "--yes", "--only", "posts", "--update")
    expect(calls.size).to eq(1)
    expect(Dir.glob("_posts/pt-br/*.md").size).to eq(1)
    expect(File.read("_posts/pt-br/2025-01-02-programacao-em-ruby.md")).to include("Olá again.")
  end

  it "does not write an answer that breaks the code blocks" do
    allow(Rawfeed::AI::Agents).to receive(:call) { |*, message:, **| reply(source_of(message).sub("```ruby\nputs 1\n```", "")) }
    expect { run("--with", "claude", "--yes", "--only", "posts") }.to raise_error(SystemExit) { |e| expect(e.status).to eq(1) }
    expect(Dir.glob("_posts/pt-br/*")).to be_empty
  end

  it "does not write YAML with different keys" do
    allow(Rawfeed::AI::Agents).to receive(:call) { |*| reply("navbar:\n  titulo: x\n") }
    expect { run("--with", "claude", "--yes", "--only", "data") }.to raise_error(SystemExit)
    expect(File).not_to exist("_data/screen/pt-br/navbar.yml")
  end

  it "does not write YAML with a changed URL or number, and skips files with nothing to translate" do
    write("_data/screen/navbar.yml", "navbar:\n  title: \"Home\"\n  url: \"https://example.com/\"\n  width: 860\n")
    write("_data/screen/head.yml", "head:\n  csp:\n    img-src: [\"https://example.com\"]\n")
    allow(Rawfeed::AI::Agents).to receive(:call) { |*| reply("navbar:\n  title: \"Início\"\n  url: \"https://exemplo.com/\"\n  width: 860\n") }
    expect { run("--with", "claude", "--yes", "--only", "data") }.to raise_error(SystemExit)
    expect(File).not_to exist("_data/screen/pt-br/navbar.yml")
    expect(Rawfeed::AI::Agents).to have_received(:call).once
  end

  it "keeps configuration values of data files and tells the AI about them" do
    write("_data/screen/blog.yml", "blog:\n  title: \"comments\"\n  provider: \"giscus\"\n")
    allow(Rawfeed::AI::Agents).to receive(:call) do |*, message:, **|
      calls << message
      reply("blog:\n  title: \"comentários\"\n  provider: \"giscus-br\"\n")
    end
    expect { run("--with", "claude", "--yes", "--only", "data") }.to raise_error(SystemExit)
    expect(calls.join).to include('blog.provider: "giscus"')
    expect(File).not_to exist("_data/screen/pt-br/blog.yml")
  end

  it "changes nothing in a dry run" do
    run("--dry-run")
    expect(calls).to be_empty
    expect(Dir.glob("_posts/pt-br/*")).to be_empty
    expect(File.read("_pages/contact.md")).not_to include("ref:")
  end

  it "fails when the AI CLI is missing, unknown or not chosen" do
    allow(Rawfeed::AI::Agents).to receive(:available?).and_return(false)
    expect { run("--with", "claude") }.to raise_error(SystemExit) { |e| expect(e.status).to eq(1) }
    expect { run("--with", "gemini") }.to raise_error(SystemExit)
    expect { run("--yes") }.to raise_error(SystemExit)
  end

  it "fails without a second language and for the default one" do
    expect { run("--with", "claude", "--lang", "en-us") }.to raise_error(SystemExit)
    write("_data/generic.yml", "layout:\n  language:\n    default: \"en-US\"\n")
    expect { run("--with", "claude") }.to raise_error(SystemExit)
  end

  it "installs the skill for interactive use" do
    run("--install-skill")
    expect(File.read(".claude/skills/rawfeed-translate/SKILL.md")).to include("name: rawfeed-translate")
    expect(File).to exist(".agents/skills/rawfeed-translate/SKILL.md")
  end
end

RSpec.describe Rawfeed::AI::Agents do
  it "runs each CLI without tools or in read-only mode" do
    Dir.mktmpdir do |dir|
      claude, = described_class.command("claude", instructions: "I", message: "M", model: "haiku", dir: dir)
      expect(claude).to include("-p", "--system-prompt", "I", "--tools", "", "--model", "haiku")
      codex, stdin, output = described_class.command("codex", instructions: "I", message: "M", model: nil, dir: dir)
      expect(codex).to include("exec", "--sandbox", "read-only", "--skip-git-repo-check").and end_with("-")
      expect(stdin).to eq("I\n\nM")
      expect(output).to end_with("answer.md")
      opencode, = described_class.command("opencode", instructions: "I", message: "M", model: nil, dir: dir)
      expect(opencode).to include("run", "--agent", "plan", "--file")
      expect(File.read(opencode[opencode.index("--file") + 1])).to eq("I\n\nM")
    end
  end

  it "reports a failed run" do
    status = instance_double(Process::Status, success?: false, exitstatus: 1)
    allow(Open3).to receive(:capture3).and_return(["Not logged in · Please run /login", "", status])
    expect { described_class.call("claude", instructions: "I", message: "M") }
      .to raise_error(described_class::Error, /status 1: Not logged in/)
  end
end

RSpec.describe "rawfeed.gemspec" do
  it "ships the translation skill (git must not ignore it)" do
    root = File.expand_path("..", __dir__)
    files = Dir.chdir(root) { Gem::Specification.load("rawfeed.gemspec").files }
    expect(files).to include("lib/rawfeed/ai/skills/rawfeed-translate/SKILL.md")
  end
end
