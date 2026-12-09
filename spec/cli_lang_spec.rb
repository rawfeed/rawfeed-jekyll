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

  def configure(list)
    File.write("_data/generic.yml", "layout:\n  language:\n    available: #{list.to_json}\n")
  end

  before { allow($stdout).to receive(:puts) }

  describe "Utils.languages" do
    it "reads the codes, normalized" do
      configure(["pt_BR", "en-us"])
      expect(Rawfeed::Utils.languages).to eq(%w[pt-br en-us])
    end

    it "is empty without the key" do
      File.write("_data/generic.yml", "title: x\n")
      expect(Rawfeed::Utils.languages).to eq([])
    end
  end

  describe "Utils.resolve_lang" do
    it "returns nil for a single-language site and rejects --lang" do
      configure(["pt-br"])
      expect(Rawfeed::Utils.resolve_lang(nil)).to be_nil
      expect { Rawfeed::Utils.resolve_lang("pt-br") }.to raise_error(SystemExit) { |e| expect(e.status).to eq(1) }
    end

    it "defaults to the first language and rejects unknown ones" do
      configure(%w[pt-br en-us])
      expect(Rawfeed::Utils.resolve_lang(nil)).to eq("pt-br")
      expect(Rawfeed::Utils.resolve_lang("EN_us")).to eq("en-us")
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
    it "creates the folders and copies the data files" do
      configure(%w[pt-br en-us])
      Rawfeed::Lang.add(%w[es-es])
      expect(Dir).to exist("_posts/es-es")
      expect(Dir).to exist("_drafts/es-es")
      expect(File).to exist("_data/screen/es-es/contact.yml")
    end

    it "rejects an invalid code" do
      expect { Rawfeed::Lang.add(%w[../x]) }.to raise_error(SystemExit)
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
