# frozen_string_literal: true

require "spec_helper"
require_relative "support/theme_site"

RSpec.describe "Archive, categories and related posts" do
  def post(title, date, tags, extra = "")
    "---\nlayout: blog/post\ntitle: #{title.to_json}\ndate: #{date} 10:00:00 +0000\ntags: #{tags}\n#{extra}---\nBody\n"
  end

  let(:posts) do
    {
      "2024-03-01-a.md" => post("Old A", "2024-03-01", "[x]", "categories: [news]\n"),
      "2025-01-01-b.md" => post("Share one", "2025-01-01", "[x]"),
      "2025-02-01-c.md" => post("Share two", "2025-02-01", "[x, y]", "categories: [news, tech]\n"),
      "2025-03-01-d.md" => post("Share two older? no, newer", "2025-03-01", "[x, y]"),
      "2025-04-01-e.md" => post("Main", "2025-04-01", "[x, y, z]"),
      "2025-05-01-f.md" => post("Share all", "2025-05-01", "[x, y, z]")
    }
  end

  def pages(extra = {})
    { "archive.md" => "---\nlayout: blog/archive\narchive_by: year\ntitle: archive\npermalink: /archive/\npublished: true\n---\n",
      "categories.md" => "---\nlayout: blog/archive\narchive_by: category\ntitle: categories\npermalink: /categories/\npublished: true\n---\n" }.merge(extra)
  end

  it "orders related posts by shared tags, then newest first" do
    ThemeSite.build(config: "timezone: UTC", posts: posts) do |site|
      html = site.read("blog/e/index.html")
      list = html[%r{<ul class="related-posts-list">.*?</ul>}m]
      titles = list.scan(%r{related-posts-list__link"[^>]*>([^<]*)</a>}).flatten
      expect(titles).to eq(["Share all", "Share two older? no, newer", "Share two", "Share one", "Old A"])
    end
  end

  it "has no related list when nothing is shared" do
    only = { "2025-01-01-a.md" => post("Alone", "2025-01-01", "[solo]") }
    ThemeSite.build(config: "timezone: UTC", posts: only) do |site|
      expect(site.read("blog/a/index.html")).not_to include("related-posts-list")
    end
  end

  it "lists posts by year, newest year first, with counts" do
    ThemeSite.build(config: "timezone: UTC", posts: posts, pages: { "archive.md" => pages["archive.md"] }) do |site|
      html = site.read("archive/index.html")
      expect(html.scan(/id="year-(\d+)"/).flatten).to eq(%w[2025 2024])
      expect(html).to include('id="year-2025">2025 <small>(5)</small>')
      expect(html).to include('href="#year-2024"')
      expect(html).to include("Old A")
    end
  end

  it "groups posts by category and skips language folders" do
    ThemeSite.build(config: "timezone: UTC", posts: posts, pages: { "categories.md" => pages["categories.md"] }) do |site|
      html = site.read("categories/index.html")
      expect(html.scan(%r{href="/categories/([a-z]+)/"}).flatten).to eq(%w[news tech])
      expect(html).to include('news/</span>', '<small>2</small>')
      expect(site.read("categories/news/index.html").scan(/posts_by_tag__list__link/).size).to eq(2)
    end
  end

  it "ships published archive and category indexes under the blog" do
    %w[archive categories].each do |name|
      source = File.read(File.join(ThemeSite::ROOT, "_pages/#{name}.md"))
      expect(source).to match(/^published: true/)
      expect(source).to include("permalink: /blog/#{name}/")
    end
  end

  it "has a copy per language (lang:add copies _pages) and lists only that language" do
    generic = File.read(File.join(ThemeSite::ROOT, "_data/generic.yml"))
                  .sub(%(    default: "en-US"), %(    default: "en-US"\n    available: ["en-US", "pt-BR"]))
    pt = "---\nlayout: blog/post\ntitle: \"Em português\"\ndate: 2025-06-01 10:00:00 +0000\ntags: [x]\n---\nTexto\n"
    archive = pages.fetch("archive.md")
    ThemeSite.build(config: "timezone: UTC", data: { "generic.yml" => generic },
                    posts: { "2025-01-01-a.md" => post("Only in default", "2025-01-01", "[x]"), "pt-br/2025-06-01-p.md" => pt },
                    pages: { "archive.md" => archive, "pt-br/archive.md" => archive }) do |site|
      expect(site.read("archive/index.html")).to include("Only in default")
      expect(site.read("archive/index.html")).not_to include("Em português")
      expect(site.read("pt-br/archive/index.html")).to include("Em português")
      expect(site.read("pt-br/archive/index.html")).not_to include("Only in default")
    end
  end
end

RSpec.describe "Tag page pagination" do
  let(:posts) do
    (1..5).to_h do |n|
      ["2025-01-0#{n}-p#{n}.md", "---\nlayout: blog/post\ntitle: \"Post #{n}\"\ndate: 2025-01-0#{n} 10:00:00 +0000\ntags: [big]\n---\nB\n"]
    end
  end

  it "lists every post and loads no script by default" do
    ThemeSite.build(config: "timezone: UTC", posts: posts) do |site|
      html = site.read("blog/tags/big/index.html")
      expect(html.scan(/posts_by_tag__list__link/).size).to eq(5)
      expect(html).not_to include("data-per-page")
      expect(html).not_to include("tag_pages.js")
    end
  end

  it "adds the pagination data and script when per_page is set" do
    yaml = File.read(File.join(ThemeSite::ROOT, "_data/screen/blog.yml")).sub("per_page: 0", "per_page: 2")
    ThemeSite.build(config: "timezone: UTC", posts: posts, data: { "screen/blog.yml" => yaml }) do |site|
      html = site.read("blog/tags/big/index.html")
      expect(html).to match(/<ul class="blog-list posts_by_tag__list"\s+data-per-page="2" data-newer="newer posts" data-older="older posts" data-counter-page="page" data-counter-of="of">/)
      expect(html).to include('<script src="/assets/js/tag_pages.js" defer></script>')
      expect(html.scan(/posts_by_tag__list__link/).size).to eq(5) # all are still in the HTML
    end
  end
end
