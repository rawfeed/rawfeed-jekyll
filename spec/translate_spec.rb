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
    allow(Rawfeed::AI::Agents).to receive(:call) do |name, instructions:, message:, model: nil, effort: nil|
      calls << { name: name, instructions: instructions, message: message, model: model, effort: effort }
      reply(portuguese(message))
    end
    # Never run the real CLIs in the specs.
    allow(Rawfeed::AI::Agents).to receive(:default_model) { |name| { "claude" => "haiku", "codex" => "gpt-6-luna", "opencode" => "opencode/x-free" }[name] }
    allow(Rawfeed::AI::Agents).to receive(:models).and_return(nil)
    allow(Rawfeed::AI::Agents).to receive(:logged_in?).and_return(true)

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
    expect(File).not_to exist("_pages/pt-br/index.md") # the index.md at the root is never translated
    expect(calls.map { |call| source_of(call[:message]) }.join).not_to include("Welcome Home.")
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

RSpec.describe Rawfeed::Translate, "commands and options" do
  around do |example|
    Dir.mktmpdir("rawfeed-translate") do |dir|
      Dir.chdir(dir) do
        example.run
      rescue SystemExit => e
        raise "unexpected exit #{e.status}"
      end
    end
  end

  let(:calls) { [] }
  let(:output) { [] }
  let(:agents) { Rawfeed::AI::Agents }

  def write(path, text)
    FileUtils.mkdir_p(File.dirname(path))
    File.write(path, text)
  end

  def reply_for(message)
    source = message[/<<<SOURCE\n(.*)\nSOURCE>>>/m, 1]
    "<<<RAWFEED_TRANSLATION\n#{source.gsub('Hello', 'Olá')}\nRAWFEED_TRANSLATION>>>"
  end

  before do
    allow($stdout).to receive(:puts) { |*lines| output.concat(lines.flatten.map(&:to_s)) }
    allow($stdout).to receive(:print)
    allow(agents).to receive(:available?).and_return(true)
    allow(agents).to receive(:models).and_return(nil)
    allow(agents).to receive(:logged_in?).and_return(true)
    allow(agents).to receive(:default_model) { |name| { "claude" => "haiku", "codex" => "gpt-6-luna", "opencode" => "opencode/x-free" }[name] }
    allow(agents).to receive(:call) do |name, message:, model: nil, effort: nil, **|
      calls << { name: name, model: model, effort: effort, message: message }
      reply_for(message)
    end

    write("_data/generic.yml", "layout:\n  language:\n    default: \"en-US\"\n    available: [\"pt-br\"]\n")
    write("_posts/2025-01-02-hello.md", "---\nlayout: blog/post\ntitle: \"Hello\"\ndate: 2025-01-02\n---\nHello.\n")
    write("_posts/2025-01-03-other.md", "---\nlayout: blog/post\ntitle: \"Other\"\ndate: 2025-01-03\n---\nHello.\n")
    write("_pages/about.md", "---\nlayout: page\ntitle: \"About\"\npermalink: /about/\n---\nHello.\n")
    write("_pixels/2025-01-04-photo.md", "---\nlayout: pixels/post\ntitle: \"Photo\"\ndate: 2025-01-04\n---\nHello.\n")
    write("_data/screen/footer.yml", "footer:\n  text: \"Hello\"\n")
    write("index.md", "---\nlayout: home\n---\nHello.\n")
  end

  def sources
    calls.map { |call| call[:message][/Source file: (\S+)/, 1] }
  end

  it "translates only the kind of each command, with only available: [pt-br]" do
    { %w[posts] => %w[_posts/2025-01-02-hello.md _posts/2025-01-03-other.md], %w[pages] => %w[_pages/about.md],
      %w[data] => %w[_data/screen/footer.yml], %w[pixels] => %w[_pixels/2025-01-04-photo.md] }.each do |kinds, files|
      calls.clear
      described_class.run(%w[-a claude -y -u], kinds: kinds)
      expect(sources).to match_array(files) if calls.any?
    end
    expect(Dir.glob("{_posts,_pages,_pixels,_data/screen}/pt-br/*").size).to eq(5)
    expect(Dir.glob("_pages/pt-br/index*")).to be_empty
  end

  it "uses the light models with medium effort by default" do
    described_class.run(%w[-a claude -y], kinds: %w[posts])
    expect(calls.first).to include(name: "claude", model: "haiku", effort: "medium")
    calls.clear
    described_class.run(%w[--agent codex --yes --update], kinds: %w[pixels])
    expect(calls.first).to include(name: "codex", model: "gpt-6-luna", effort: "medium")
  end

  it "passes -m and -e, and ignores the effort with OpenCode" do
    described_class.run(%w[-a codex -m gpt-6-sol -e high -y], kinds: %w[posts])
    expect(calls.first).to include(model: "gpt-6-sol", effort: "high")
    calls.clear
    described_class.run(%w[-a opencode -e banana -y], kinds: %w[pages])
    expect(calls.first).to include(name: "opencode", model: "opencode/x-free", effort: nil)
  end

  it "rejects an effort other than low, medium or high" do
    expect { described_class.run(%w[-a claude -e max -y], kinds: %w[posts]) }.to raise_error(SystemExit) { |e| expect(e.status).to eq(1) }
    expect(calls).to be_empty
  end

  it "skips the files given with --ignore (name, path or glob)" do
    described_class.run(["-a", "claude", "-y", "-i", "2025-01-02-hello.md,_pages/*.md, footer.yml"])
    expect(sources).to contain_exactly("_posts/2025-01-03-other.md", "_pixels/2025-01-04-photo.md")
    expect(output.join("\n")).to include("ignored (--ignore)")
  end

  it "translates the blog page into _pages/<code>/blog/index.md, keeping its address and adding no ref" do
    write("blog/index.md", "---\nlayout: blog/index\ntitle: \"Hello\"\npermalink: /blog/\n---\nHello.\n")
    FileUtils.mkdir_p("_pages/pt-br/blog")
    File.write("_pages/pt-br/blog/index.md", File.read("blog/index.md")) # the copy made by lang:add
    described_class.run(%w[-a claude -y -i about.md], kinds: %w[pages])
    expect(sources).to eq(["blog/index.md"])
    text = File.read("_pages/pt-br/blog/index.md")
    expect(text).to include("Olá.", %(permalink: "/blog/"))
    expect(text).not_to include("ref:")
    expect(File.read("blog/index.md")).not_to include("ref:")
    expect(Dir.glob("_pages/pt-br/**/*.md")).to eq(["_pages/pt-br/blog/index.md"])
  end

  it "warns about an --ignore pattern that matches nothing" do
    described_class.run(%w[-a claude -n -i nothing.md], kinds: %w[posts])
    expect(output.join("\n")).to include("--ignore nothing.md: no file matches it")
  end

  it "stops at a spent quota, with exit status 2" do
    allow(agents).to receive(:call).and_raise(agents::Error.new("claude exited with status 1: usage limit reached", :quota))
    expect { described_class.run(%w[-a claude -y], kinds: %w[posts]) }.to raise_error(SystemExit) { |e| expect(e.status).to eq(2) }
    expect(agents).to have_received(:call).once
    expect(output.join("\n")).to include("usage limit reached", "2 file(s) left untranslated")
  end

  it "stops when the session expires during the run" do
    allow(agents).to receive(:call).and_raise(agents::Error.new("Not logged in", :auth))
    expect { described_class.run(%w[-a codex -y], kinds: %w[posts]) }.to raise_error(SystemExit) { |e| expect(e.status).to eq(1) }
    expect(agents).to have_received(:call).once
    expect(output.join("\n")).to include("codex login")
  end

  it "refuses an agent that is not logged in, before calling it" do
    allow(agents).to receive(:logged_in?).and_return(false)
    expect { described_class.run(%w[-a claude -y], kinds: %w[posts]) }.to raise_error(SystemExit)
    expect(output.join("\n")).to include("claude auth login")
    expect(calls).to be_empty
  end

  it "explains a missing agent and a missing language" do
    allow(agents).to receive(:available?).and_return(false)
    expect { described_class.run(%w[-a codex], kinds: %w[posts]) }.to raise_error(SystemExit)
    expect(output.join("\n")).to include("not installed", "developers.openai.com")
    write("_data/generic.yml", "layout:\n  language:\n    default: \"en-US\"\n")
    expect { described_class.run(%w[-a claude], kinds: %w[posts]) }.to raise_error(SystemExit)
    expect(output.join("\n")).to include("rawfeed lang:add")
  end

  it "rejects unknown options and options of other commands" do
    expect { described_class.run(%w[-a claude --bogus], kinds: %w[posts]) }.to raise_error(SystemExit)
    expect { described_class.run(%w[-a claude --only pages], kinds: %w[posts]) }.to raise_error(SystemExit)
    expect { described_class.run(%w[-a claude -m]) }.to raise_error(SystemExit)
  end

  it "lists the models of an agent, marking the default" do
    allow(agents).to receive(:models).with("codex").and_return([{ id: "gpt-6-sol", note: "GPT-6-Sol" }, { id: "gpt-6-luna", note: nil }])
    described_class.list_models(%w[-a codex -lm])
    text = output.join("\n").gsub(/\e\[[\d;]*m/, "")
    expect(text).to include("gpt-6-sol  GPT-6-Sol", "gpt-6-luna")
    expect(text).to match(/\* gpt-6-luna/)
  end

  it "shows the status of every agent" do
    allow(agents).to receive(:available?) { |name| name != "opencode" }
    allow(agents).to receive(:logged_in?) { |name, *| name == "claude" }
    described_class.status
    text = output.join("\n")
    expect(text).to include("logged in", "not logged in - run: codex login", "not installed - https://opencode.ai/docs")
  end
end

RSpec.describe Rawfeed::Utils, ".parse_options" do
  before { allow($stdout).to receive(:puts) }

  it "reads short and long spellings, = values and flags" do
    options = described_class.parse_options(%w[-a claude --model=haiku -y --lang pt-br],
                                            values: { agent: %w[-a], model: %w[-m --model], lang: %w[-l --lang] },
                                            flags: { yes: %w[-y] })
    expect(options).to eq(agent: "claude", model: "haiku", yes: true, lang: "pt-br")
  end

  it "fails on a missing value or an unknown argument" do
    expect { described_class.parse_options(%w[-m], values: { model: %w[-m] }) }.to raise_error(SystemExit)
    expect { described_class.parse_options(%w[stray], values: {}) }.to raise_error(SystemExit)
  end
end

RSpec.describe Rawfeed::AI::Agents do
  it "builds the effort into each command line" do
    Dir.mktmpdir do |dir|
      claude, = described_class.command("claude", instructions: "I", message: "M", model: "haiku", effort: "medium", dir: dir)
      expect(claude.each_cons(2).to_a).to include(["--effort", "medium"], ["--model", "haiku"])
      codex, = described_class.command("codex", instructions: "I", message: "M", model: "gpt-6-luna", effort: "low", dir: dir)
      expect(codex.each_cons(2).to_a).to include(["-c", 'model_reasoning_effort="low"'])
      opencode, = described_class.command("opencode", instructions: "I", message: "M", model: "x/y-free", effort: "high", dir: dir)
      expect(opencode.join(" ")).not_to include("effort", "high")
    end
  end

  it "tells a spent quota and a lost login from other failures" do
    expect(described_class.classify("Claude AI usage limit reached|1765")).to eq(:quota)
    expect(described_class.classify("You've hit your usage limit. Try again later.")).to eq(:quota)
    expect(described_class.classify("Error: 429 Too Many Requests")).to eq(:quota)
    expect(described_class.classify("Not logged in · Please run /login")).to eq(:auth)
    expect(described_class.classify("401 Unauthorized")).to eq(:auth)
    expect(described_class.classify("syntax error")).to eq(:other)
  end

  it "classifies the error of a failed run" do
    status = instance_double(Process::Status, success?: false, exitstatus: 1)
    allow(Open3).to receive(:capture3).and_return(["", "You've hit your usage limit", status])
    expect { described_class.call("codex", instructions: "I", message: "M") }
      .to raise_error(described_class::Error) { |e| expect(e.kind).to eq(:quota) }
  end

  it "picks the newest Luna for Codex and a free model for OpenCode" do
    catalog = { "models" => [{ "slug" => "gpt-6-sol", "visibility" => "list", "priority" => 1 },
                             { "slug" => "gpt-6-luna", "visibility" => "list", "priority" => 8 },
                             { "slug" => "gpt-5.6-luna", "visibility" => "list", "priority" => 11 },
                             { "slug" => "gpt-7-luna", "visibility" => "hide", "priority" => 0 }] }
    allow(described_class).to receive(:capture).with("codex", "debug", "models").and_return([catalog.to_json, "", true])
    allow(described_class).to receive(:capture).with("opencode", "models").and_return(["opencode/big\nopencode/small-free\n", "", true])
    expect(described_class.default_model("codex")).to eq("gpt-6-luna")
    expect(described_class.default_model("opencode")).to eq("opencode/small-free")
    expect(described_class.default_model("claude")).to eq("haiku")
  end

  it "falls back to a known Luna when the Codex catalog cannot be read" do
    allow(described_class).to receive(:capture).and_return(nil)
    expect(described_class.default_model("codex")).to eq("gpt-6-luna")
    expect(described_class.default_model("opencode")).to be_nil
  end

  it "checks the login of each agent" do
    allow(ENV).to receive(:[]).and_call_original
    allow(ENV).to receive(:[]).with("ANTHROPIC_API_KEY").and_return(nil)
    allow(ENV).to receive(:[]).with("CODEX_API_KEY").and_return(nil)
    allow(ENV).to receive(:[]).with("OPENAI_API_KEY").and_return(nil)
    allow(described_class).to receive(:capture).with("claude", "auth", "status").and_return(['{"loggedIn": false}', "", true])
    allow(described_class).to receive(:capture).with("codex", "login", "status").and_return(["Not logged in", "", false])
    allow(described_class).to receive(:capture).with("opencode", "auth", "list").and_return(["OpenCode  Personal  stored", "", true])
    expect(described_class.logged_in?("claude")).to be(false)
    expect(described_class.logged_in?("codex")).to be(false)
    expect(described_class.logged_in?("opencode", "opencode/x-free")).to be(true)
    expect(described_class.logged_in?("opencode", "anthropic/claude-x")).to be(false)
    expect(described_class.logged_in?("opencode", "opencode/paid")).to be(true)
  end
end

RSpec.describe Rawfeed::AI::Agents, "command lines" do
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
