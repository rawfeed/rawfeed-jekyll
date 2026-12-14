# frozen_string_literal: true

require "spec_helper"
require "json"
require_relative "support/theme_site"

RSpec.describe "Search index" do
  def post(title, extra, body)
    "---\nlayout: blog/post\ntitle: #{title.to_json}\ndate: 2025-01-02 10:00:00 +0000\ntags: [alpha, beta]\n#{extra}\n---\n#{body}\n"
  end

  let(:posts) do
    {
      "2025-01-02-a.md" => post("First", "description: \"A short summary\"", "Body with **bold** and a needle word. " + ("long text " * 300)),
      "2025-01-03-b.md" => post("Second", "", "Starts here.\n\nNo description, so the excerpt comes from the text.")
    }
  end

  def index(site, path = "assets/json/blog_search.json")
    JSON.parse(site.read(path))
  end

  def blog_yml(extra)
    File.read(File.join(ThemeSite::ROOT, "_data/screen/blog.yml")).sub("    content: false # true: also search the text of the posts", extra)
  end

  it "has title, date, tags, url and an excerpt, and no full text by default" do
    ThemeSite.build(config: "timezone: UTC", posts: posts) do |site|
      data = index(site)
      first = data.find { |p| p["title"] == "First" }
      second = data.find { |p| p["title"] == "Second" }
      expect(first.keys).to eq(%w[title date tags excerpt url])
      expect(first["excerpt"]).to eq("A short summary")
      expect(first["tags"]).to eq("alpha, beta")
      expect(second["excerpt"]).to include("Starts here.")
      expect(data.map { |p| p["excerpt"].length }.max).to be <= 200
    end
  end

  it "adds the text, limited in size, when content is true" do
    yaml = blog_yml("    content: true").sub("content_length: 1000", "content_length: 120")
    ThemeSite.build(config: "timezone: UTC", posts: posts, data: { "screen/blog.yml" => yaml }) do |site|
      first = index(site).find { |p| p["title"] == "First" }
      expect(first["content"]).to start_with("Body with bold and a needle word.")
      expect(first["content"]).not_to include("<")
      expect(first["content"].length).to be <= 120
    end
  end

  it "feeds Fuse with the keys and weights from blog.yml" do
    yaml = blog_yml("    content: true").sub("title: 3", "title: 5")
    ThemeSite.build(config: "timezone: UTC", posts: posts, data: { "screen/blog.yml" => yaml }) do |site|
      js = site.read("assets/js/search.js")
      expect(js).to include("{ name: 'title', weight: 5 }")
      expect(js).to include("{ name: 'excerpt', weight: 1 }")
      expect(js).to include("{ name: 'content', weight: 0.5 }")
      expect(js).to include("ignoreLocation: true")
    end
    ThemeSite.build(config: "timezone: UTC", posts: posts) do |site|
      expect(site.read("assets/js/search.js")).not_to include("name: 'content'")
    end
  end

  it "keeps the language filter" do
    generic = File.read(File.join(ThemeSite::ROOT, "_data/generic.yml"))
                  .sub(%(    default: "en-US"), %(    default: "en-US"\n    available: ["en-US", "pt-BR"]))
    pt = "---\nlayout: blog/post\ntitle: \"Em português\"\ndate: 2025-01-04 10:00:00 +0000\ntags: [x]\n---\nTexto\n"
    ThemeSite.build(config: "timezone: UTC", data: { "generic.yml" => generic },
                    posts: { "2025-01-02-a.md" => post("First", "", "x"), "pt-br/2025-01-04-p.md" => pt }) do |site|
      expect(index(site).map { |p| p["title"] }).to eq(["First"])
      expect(index(site, "assets/json/pt-br/blog_search.json").map { |p| p["title"] }).to eq(["Em português"])
    end
  end
end
