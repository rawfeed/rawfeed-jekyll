# frozen_string_literal: true

require "spec_helper"
require "json"
require "rexml/document"
require_relative "support/theme_site"

RSpec.describe Rawfeed::Feeds do
  it "plans nothing by default" do
    expect(described_class.plan(described_class::DEFAULTS, [], { nil => %w[a] })).to eq([])
  end

  it "plans tag and language feeds with the formats asked" do
    settings = described_class::DEFAULTS.merge("json" => true, "tags" => true, "languages" => true)
    plan = described_class.plan(settings, %w[en-us pt-br], { "en-us" => ["Ruby on Rails"], "pt-br" => [] })
    paths = plan.map(&:first)
    expect(paths).to include("feed.json", "feed/en-us.xml", "feed/en-us.json", "feed/pt-br.xml",
                             "feed/en-us/tags/ruby-on-rails.xml", "feed/en-us/tags/ruby-on-rails.json")
    expect(paths.grep(%r{pt-br/tags})).to be_empty
  end

  it "ignores language feeds on a single-language site" do
    settings = described_class::DEFAULTS.merge("languages" => true)
    expect(described_class.plan(settings, %w[en-us], { nil => [] })).to eq([])
  end
end

RSpec.describe "Feeds in a built site" do
  def post(title, date, tags, body = "Body **bold**")
    "---\nlayout: blog/post\ntitle: #{title.to_json}\ndescription: \"About #{title}\"\ndate: #{date} 10:00:00 +0000\ntags: #{tags}\n---\n#{body}\n"
  end

  let(:posts) do
    { "2025-01-01-a.md" => post("Alpha & <b>", "2025-01-01", "[ruby, web]"),
      "2025-02-01-b.md" => post("Beta", "2025-02-01", "[web]"),
      "2025-03-01-c.md" => post("Gamma", "2025-03-01", "[ruby]") }
  end

  def generic(feeds_yaml)
    File.read(File.join(ThemeSite::ROOT, "_data/generic.yml")).sub(/^feeds:\n.*?\n\n/m, "feeds:\n#{feeds_yaml}\n\n")
  end

  let(:cfg) { "timezone: UTC\nurl: \"https://example.com\"" }

  it "makes no extra feed and no link by default" do
    ThemeSite.build(config: cfg, posts: posts) do |site|
      expect(site.exist?("feed.json")).to be(false)
      expect(site.exist?("feed/tags/ruby.xml")).to be(false)
      expect(site.read("index.html")).not_to include("feed+json")
    end
  end

  it "writes a valid JSON Feed with summaries, and links it" do
    ThemeSite.build(config: cfg, posts: posts, data: { "generic.yml" => generic("  json: true\n  limit: 2") }) do |site|
      feed = JSON.parse(site.read("feed.json"))
      expect(feed["version"]).to eq("https://jsonfeed.org/version/1.1")
      expect(feed["feed_url"]).to eq("https://example.com/feed.json")
      expect(feed["items"].map { |i| i["title"] }).to eq(["Gamma", "Beta"]) # newest first, limited
      expect(feed["items"].first).to include("url" => "https://example.com/blog/c/", "summary" => "About Gamma", "tags" => ["ruby"])
      expect(feed["items"].first).not_to have_key("content_html")
      expect(site.read("index.html")).to include('<link rel="alternate" type="application/feed+json" title="rawfeed" href="/feed.json">')
    end
  end

  it "puts the full HTML of each post in the feed when full_content is true" do
    ThemeSite.build(config: cfg, posts: posts, data: { "generic.yml" => generic("  json: true\n  full_content: true") }) do |site|
      item = JSON.parse(site.read("feed.json"))["items"].last
      expect(item["content_html"]).to include("<strong>bold</strong>")
    end
  end

  it "makes one valid Atom and JSON feed per tag" do
    ThemeSite.build(config: cfg, posts: posts, data: { "generic.yml" => generic("  json: true\n  tags: true\n  full_content: true") }) do |site|
      atom = REXML::Document.new(site.read("feed/tags/ruby.xml"))
      titles = atom.get_elements("//entry/title").map(&:text)
      expect(titles).to eq(["Gamma", "Alpha & <b>"])
      expect(atom.get_elements("//entry/content").first.text).to include("<strong>bold</strong>")
      expect(atom.root.elements["id"].text).to eq("https://example.com/feed/tags/ruby.xml")
      expect(JSON.parse(site.read("feed/tags/web.json"))["items"].map { |i| i["title"] }).to eq(["Beta", "Alpha & <b>"])
      expect(site.exist?("feed/tags/nothing.xml")).to be(false)
    end
  end

  it "makes a feed per language on a multilingual site" do
    base = generic("  json: true\n  languages: true\n  tags: true")
    base = base.sub(%(    default: "en-US"), %(    default: "en-US"\n    available: ["en-US", "pt-BR"]))
    pt = "---\nlayout: blog/post\ntitle: \"Em português\"\ndate: 2025-06-01 10:00:00 +0000\ntags: [web]\n---\nTexto\n"
    ThemeSite.build(config: cfg, data: { "generic.yml" => base },
                    posts: posts.merge("pt-br/2025-06-01-p.md" => pt)) do |site|
      en = JSON.parse(site.read("feed/en-us.json"))
      pt_feed = JSON.parse(site.read("feed/pt-br.json"))
      expect(en["items"].map { |i| i["title"] }).not_to include("Em português")
      expect(pt_feed["items"].map { |i| i["title"] }).to eq(["Em português"])
      expect(pt_feed["language"]).to eq("pt-BR")
      expect(site.exist?("feed/pt-br/tags/web.xml")).to be(true)
      expect(site.exist?("feed/pt-br/tags/ruby.xml")).to be(false)
      expect(site.read("pt-br/index.html")).to include('href="/feed/pt-br.json"')
    end
  end
end
