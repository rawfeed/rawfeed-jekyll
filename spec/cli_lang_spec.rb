# frozen_string_literal: true

require "spec_helper"
require "tmpdir"

RSpec.describe "CLI language support" do
  around do |example|
    Dir.mktmpdir("rawfeed-lang") do |dir|
      Dir.chdir(dir) do
        FileUtils.mkdir_p("_data/screen")
        File.write("_data/screen/contact.yml", "a: 1\n")
        example.run
      end
    end
  end

  def configure(others, default: "en-US")
    File.write("_data/generic.yml", "layout:\n  language:\n    default: #{default.to_json}\n    available: #{others.to_json}\n")
  end

  before { allow($stdout).to receive(:puts) }

  describe "Utils.languages" do
    it "lists the default first, normalized" do
      configure(["pt_BR"])
      expect(Rawfeed::Utils.languages).to eq(%w[en-us pt-br])
    end

    it "is just English without the file" do
      expect(Rawfeed::Utils.languages).to eq(["en-us"])
    end
  end

  describe "Utils.resolve_lang" do
    before { configure(["pt-br"]) }

    it "keeps the default language at the root" do
      expect(Rawfeed::Utils.resolve_lang(nil)).to be_nil
      expect(Rawfeed::Utils.resolve_lang("en_US")).to be_nil
    end

    it "uses the folder of another language and rejects unknown ones" do
      expect(Rawfeed::Utils.resolve_lang("PT_br")).to eq("pt-br")
      expect { Rawfeed::Utils.resolve_lang("fr-fr") }.to raise_error(SystemExit) { |e| expect(e.status).to eq(1) }
    end
  end

  describe "Utils.cli_options" do
    it "reads --name value and --name=value and keeps the rest" do
      opts, rest = Rawfeed::Utils.cli_options(%w[a --lang pt-br --ref=x b], %w[lang ref])
      expect(opts).to eq(lang: "pt-br", ref: "x")
      expect(rest).to eq(%w[a b])
    end

    it "fails when the value is missing" do
      expect { Rawfeed::Utils.cli_options(%w[--lang], %w[lang]) }.to raise_error(SystemExit)
    end
  end

  describe "lang:add" do
    let(:generic) do
      <<~YML
        title: x # keep me
        # Languages.
        layout:
          language:
            default: "en-US"
        #     available: ["en-us", "pt-br", "es-es"]

        default:
          separator: ";"
      YML
    end

    before do
      File.write("_data/generic.yml", generic)
      FileUtils.mkdir_p("_pages")
      File.write("_pages/contact.md", "---\npermalink: /contact/\n---\n")
      File.write("index.md", "---\npermalink: /\n---\n")
    end

    it "creates the folders and copies the data and page files" do
      Rawfeed::Lang.add(%w[pt-br])
      %w[_posts/pt-br _drafts/pt-br _pixels/pt-br].each { |dir| expect(Dir).to exist(dir) }
      expect(File).to exist("_data/screen/pt-br/contact.yml")
      expect(File).to exist("_pages/pt-br/contact.md")
      expect(File).to exist("_pages/pt-br/index.md")
    end

    it "turns the language on in generic.yml and keeps the comments" do
      Rawfeed::Lang.add(%w[pt-br])
      text = File.read("_data/generic.yml")
      expect(text).to include('    available: ["en-us", "pt-br"]', "# keep me", "# Languages.", 'separator: ";"')
      Rawfeed::Lang.add(%w[es-es])
      expect(File.read("_data/generic.yml")).to include('available: ["en-us", "pt-br", "es-es"]')
      expect(Rawfeed::Utils.languages).to eq(%w[en-us pt-br es-es])
    end

    it "adds the layout block when the file has none" do
      File.write("_data/generic.yml", "title: x\n")
      Rawfeed::Lang.add(%w[pt-br])
      expect(Rawfeed::Utils.languages).to eq(%w[en-us pt-br])
    end

    it "leaves a file it cannot edit safely and prints the line" do
      original = "layout: {language: {default: en-us}}\n"
      File.write("_data/generic.yml", original)
      Rawfeed::Lang.add(%w[pt-br])
      expect(File.read("_data/generic.yml")).to eq(original)
      expect($stdout).to have_received(:puts).with(/available: \["en-us", "pt-br"\]/)
    end

    it "does not overwrite translated files" do
      FileUtils.mkdir_p("_pages/pt-br")
      File.write("_pages/pt-br/contact.md", "mine")
      Rawfeed::Lang.add(%w[pt-br])
      expect(File.read("_pages/pt-br/contact.md")).to eq("mine")
    end

    it "rejects the default language and invalid codes" do
      expect { Rawfeed::Lang.add(%w[en-us]) }.to raise_error(SystemExit)
      expect { Rawfeed::Lang.add(%w[../x]) }.to raise_error(SystemExit)
    end

    it "copies the blog, tags and pixels pages into _pages/<code>/ so they can be translated" do
      %w[blog/index.md blog/tags/index.md pixels/index.md].each do |rel|
        FileUtils.mkdir_p(File.dirname(rel))
        File.write(rel, "---\npermalink: /#{File.dirname(rel)}/\n---\n")
      end
      Rawfeed::Lang.add(%w[pt-br])
      %w[blog/index.md blog/tags/index.md pixels/index.md].each do |rel|
        expect(File.read("_pages/pt-br/#{rel}")).to eq(File.read(rel))
      end
    end
  end

  describe "lang:rm" do
    before do
      File.write("_data/generic.yml", "# keep me\nlayout:\n  language:\n    default: \"en-US\"\n    available: [\"en-us\", \"pt-br\", \"es-es\"]\n")
      %w[_posts _pages _pixels _drafts].each { |dir| FileUtils.mkdir_p("#{dir}/pt-br") }
      FileUtils.mkdir_p("_pages/pt-br/blog")
      File.write("_pages/pt-br/blog/index.md", "x")
      FileUtils.mkdir_p("_data/screen/pt-br")
      FileUtils.mkdir_p("_posts/es-es")
    end

    it "deletes every folder of the language and turns it off, keeping the others" do
      Rawfeed::Lang.remove(%w[pt-br -y])
      %w[_posts _pages _pixels _drafts _data/screen].each { |dir| expect(Dir).not_to exist("#{dir}/pt-br") }
      expect(Dir).to exist("_posts/es-es")
      expect(File).to exist("_data/screen/contact.yml")
      text = File.read("_data/generic.yml")
      expect(text).to include("# keep me", 'available: ["en-us", "es-es"]')
      expect(Rawfeed::Utils.languages).to eq(%w[en-us es-es])
    end

    it "asks first and keeps everything on no" do
      allow(Rawfeed::Utils).to receive(:read_answer).and_return("n")
      Rawfeed::Lang.remove(%w[pt-br])
      expect(Dir).to exist("_pages/pt-br/blog")
      expect(Rawfeed::Utils.languages).to include("pt-br")
    end

    it "comments the available line out again when only the default is left, and lang:add turns it back on" do
      Rawfeed::Lang.remove(%w[pt-br -y])
      Rawfeed::Lang.remove(%w[es-es -y])
      text = File.read("_data/generic.yml")
      expect(text).to include("# keep me", '#     available: ["en-us", "pt-br", "es-es"]')
      expect(Rawfeed::Utils.languages).to eq(["en-us"])
      Rawfeed::Lang.add(%w[fr-fr])
      expect(Rawfeed::Utils.languages).to eq(%w[en-us fr-fr])
    end

    it "accepts one language at a time" do
      expect { Rawfeed::Lang.remove(%w[pt-br es-es -y]) }.to raise_error(SystemExit)
      expect { Rawfeed::Lang.add(%w[pt-br extra]) }.to raise_error(SystemExit)
      expect(Dir).to exist("_pages/pt-br")
    end

    it "refuses the default language and says when there is nothing to remove" do
      expect { Rawfeed::Lang.remove(%w[en-us -y]) }.to raise_error(SystemExit) { |e| expect(e.status).to eq(1) }
      Rawfeed::Lang.remove(%w[fr-fr -y])
      expect($stdout).to have_received(:puts).with(/nothing of fr-fr to remove/)
    end
  end

  describe "post:draft" do
    it "keeps the language folder when moving a draft" do
      FileUtils.mkdir_p("_drafts/pt-br")
      File.write("_drafts/pt-br/2025-01-01-ola.md", "x")
      Rawfeed::Post.move_file("_drafts/pt-br/2025-01-01-ola.md")
      expect(File).to exist("_posts/pt-br/2025-01-01-ola.md")
    end
  end
end
