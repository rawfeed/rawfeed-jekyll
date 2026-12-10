# frozen_string_literal: true

require "spec_helper"

RSpec.describe Rawfeed::I18n::Language do
  describe ".normalize" do
    it "accepts the usual spellings of a language code" do
      expect(described_class.normalize("pt-br")).to eq("pt-br")
      expect(described_class.normalize("pt_BR")).to eq("pt-br")
      expect(described_class.normalize("  PT-br ")).to eq("pt-br")
      expect(described_class.normalize("fr")).to eq("fr")
    end

    it "rejects values that are not language codes" do
      expect(described_class.normalize("")).to be_nil
      expect(described_class.normalize(nil)).to be_nil
      expect(described_class.normalize("../etc")).to be_nil
      expect(described_class.normalize("english")).to be_nil
      expect(described_class.normalize("p")).to be_nil
    end
  end

  describe "derived forms" do
    let(:lang) { described_class.new("pt-br") }

    it "builds the html lang, the og:locale and the datelang key" do
      expect(lang.bcp47).to eq("pt-BR")
      expect(lang.og).to eq("pt_BR")
      expect(lang.language).to eq("pt")
    end

    it "capitalizes script subtags" do
      expect(described_class.new("zh-hant-tw").bcp47).to eq("zh-Hant-TW")
    end

    it "uses the exact datelang key, then the same language, then English" do
      keys = %w[en_US pt_PT pt_BR es_ES]
      expect(lang.datelang_key(keys)).to eq("pt_BR")
      expect(described_class.new("pt-ao").datelang_key(keys)).to eq("pt_PT")
      expect(described_class.new("ko-kr").datelang_key(keys)).to eq("en_US")
    end

    it "labels a language with its own name, or the configured one" do
      expect(lang.label).to eq("Português (Brasil)")
      expect(described_class.new("pt-br", "Brasileiro").label).to eq("Brasileiro")
      expect(described_class.new("xx-yy").label).to eq("xx-YY")
    end
  end
end

RSpec.describe Rawfeed::I18n do
  def site_with(language)
    generic = language.nil? ? {} : { "layout" => { "language" => language } }
    double("site", data: { "generic" => generic })
  end

  def codes(language)
    described_class.languages(site_with(language)).map(&:code)
  end

  before { allow(Jekyll.logger).to receive(:warn) }

  it "always has the default language, English when nothing is set" do
    expect(codes(nil)).to eq(["en-us"])
    expect(codes({ "default" => "pt_BR" })).to eq(["pt-br"])
    expect(codes({ "available" => "pt-br" })).to eq(["en-us"])
  end

  it "reads the old default.lang key when layout.language.default is missing" do
    expect(described_class.default_code({ "default" => { "lang" => "es-ES" } })).to eq("es-es")
    generic = { "default" => { "lang" => "es-ES" }, "layout" => { "language" => { "default" => "fr" } } }
    expect(described_class.default_code(generic)).to eq("fr")
  end

  it "puts the default first and adds the other available languages once" do
    language = { "default" => "en-US", "available" => ["pt-br", "en-us", "PT-BR", "../x", nil, "es-es"] }
    expect(codes(language)).to eq(%w[en-us pt-br es-es])
    expect(Jekyll.logger).to have_received(:warn).with("i18n:", /invalid language/).twice
  end

  it "keeps a configured name, also for the default" do
    language = { "default" => "en-us", "available" => [{ "code" => "en_US", "name" => "English" }, "pt-br"] }
    expect(described_class.languages(site_with(language)).first.label).to eq("English")
  end

  it "is enabled only with a second language" do
    expect(described_class.enabled?(site_with({ "default" => "pt-br", "available" => ["pt-br"] }))).to be(false)
    expect(described_class.enabled?(site_with({ "default" => "en-us", "available" => ["pt-br"] }))).to be(true)
  end

  it "maps Japanese and Chinese to their datelang keys" do
    keys = %w[en_US jp_JP ch_CH]
    expect(Rawfeed::I18n::Language.new("ja-jp").datelang_key(keys)).to eq("jp_JP")
    expect(Rawfeed::I18n::Language.new("zh-cn").datelang_key(keys)).to eq("ch_CH")
  end
end
