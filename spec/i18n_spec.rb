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
      expect(described_class.new("ja-jp").datelang_key(keys)).to eq("en_US")
    end

    it "labels a language with its own name, or the configured one" do
      expect(lang.label).to eq("Português (Brasil)")
      expect(described_class.new("pt-br", "Brasileiro").label).to eq("Brasileiro")
      expect(described_class.new("xx-yy").label).to eq("xx-YY")
    end
  end
end

RSpec.describe Rawfeed::I18n do
  def site_with(available)
    generic = available.nil? ? {} : { "layout" => { "language" => { "available" => available } } }
    double("site", data: { "generic" => generic })
  end

  before { allow(Jekyll.logger).to receive(:warn) }

  it "returns no languages when the key is missing or not a list" do
    expect(described_class.languages(site_with(nil))).to eq([])
    expect(described_class.languages(site_with("pt-br"))).to eq([])
  end

  it "keeps the order, accepts hashes, skips invalid and repeated entries" do
    list = ["pt-br", { "code" => "en_US", "name" => "English" }, "PT-BR", "../x", nil, "es-es"]
    langs = described_class.languages(site_with(list))
    expect(langs.map(&:code)).to eq(%w[pt-br en-us es-es])
    expect(langs[1].label).to eq("English")
    expect(Jekyll.logger).to have_received(:warn).with("i18n:", /invalid language/).twice
  end

  it "is enabled only with two or more languages" do
    expect(described_class.enabled?(site_with(["pt-br"]))).to be(false)
    expect(described_class.enabled?(site_with(%w[pt-br en-us]))).to be(true)
  end
end
