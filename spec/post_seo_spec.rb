# frozen_string_literal: true

require "spec_helper"
require "json"
require_relative "support/theme_site"

RSpec.describe "Post and head templates" do
  def post(extra = "")
    <<~MD
      ---
      layout: blog/post
      title: "using GitHub with Jekyll"
      description: "A post"
      author: "Ann"
      date: 2025-01-02 10:00:00 +0000
      #{extra}
      tags: [one]
      ---
      Body
    MD
  end

  def json_ld(html)
    JSON.parse(html[%r{<script type="application/ld\+json">(.*?)</script>}m, 1])
  end

  it "uses update_date for dt-modified and dateModified" do
    ThemeSite.build(config: "timezone: UTC", posts: { "2025-01-02-a.md" => post("update_date: 2025-03-04 11:00:00 +0000") }) do |site|
      html = site.read("blog/a/index.html")
      expect(html).to match(/class="post-meta__value dt-modified"\s+datetime="2025-03-04T11:00:00\+00:00"/)
      expect(json_ld(html)["dateModified"]).to eq("2025-03-04T11:00:00+00:00")
      expect(json_ld(html)["datePublished"]).to eq("2025-01-02T10:00:00+00:00")
    end
  end

  it "has no dateModified or dt-modified without update_date" do
    ThemeSite.build(config: "timezone: UTC", posts: { "2025-01-02-a.md" => post }) do |site|
      html = site.read("blog/a/index.html")
      expect(html).not_to include("dt-modified")
      expect(json_ld(html)).not_to have_key("dateModified")
    end
  end

  it "capitalizes only the first letter of the title" do
    ThemeSite.build(config: "timezone: UTC", posts: { "2025-01-02-a.md" => post }) do |site|
      html = site.read("blog/a/index.html")
      expect(html).to match(%r{<title>\s*Using GitHub with Jekyll\s*\|})
    end
  end
end

RSpec.describe "Page metadata" do
  it "uses the same styles as posts and keeps the two timestamps distinct" do
    page = <<~MD
      ---
      layout: page
      title: Example
      permalink: /example/
      date: 2025-01-02 10:00:00 +0000
      update_date: 2025-03-04 11:00:00 +0000
      ---
      Example body
    MD
    undated = page.gsub(/^.*date:.*\n/, "").sub("/example/", "/undated/")
    data = {
      "screen/pt-br/blog.yml" => "blog:\n  post:\n    date_label: Publicado em\n",
      "screen/pt-br/page.yml" => "page:\n  updated_on: Atualizado em\n"
    }
    pages = { "example.md" => page, "undated.md" => undated, "pt-br/example.md" => page }
    ThemeSite.build(config: "timezone: UTC", pages: pages, data: data) do |site|
      html = site.read("example/index.html")
      expect(html).to include('class="page-content markdown-content"', 'class="post-meta page-meta"')
      expect(html).to include('class="post-meta__value dt-published" datetime="2025-01-02T10:00:00+00:00"')
      expect(html).to include('class="post-meta__value dt-modified" datetime="2025-03-04T11:00:00+00:00"')
      expect(site.read("undated/index.html")).not_to include("dt-published", "dt-modified")
      expect(site.read("pt-br/example/index.html")).to include("Publicado em", "Atualizado em")
    end
  end
end

RSpec.describe "Licenses page title" do
  it "keeps the case after the first letter" do
    page = "---\nlayout: licenses\ntitle: \"third-party GitHub licenses\"\npermalink: /lic/\n---\nx\n"
    ThemeSite.build(files: { "lic.md" => page }) do |site|
      expect(site.read("lic/index.html")).to include("Third-party GitHub licenses</h1>")
    end
  end
end

RSpec.describe "Social sharing tags" do
  def post(extra = "")
    "---\nlayout: blog/post\ntitle: \"Hello & <b>\"\ndate: 2025-01-02 10:00:00 +0000\n#{extra}\ntags: [one]\n---\nBody\n"
  end

  def json_ld(html)
    JSON.parse(html[%r{<script type="application/ld\+json">(.*?)</script>}m, 1])
  end

  def cfg
    "timezone: UTC\nurl: \"https://example.com\""
  end

  it "uses article metadata, the page image and a large card for posts" do
    ThemeSite.build(config: cfg, posts: { "2025-01-02-a.md" => post("image: /assets/images/a.png\nupdate_date: 2025-02-03 09:00:00 +0000") }) do |site|
      html = site.read("blog/a/index.html")
      expect(html).to include('<meta property="og:type" content="article">')
      expect(html).to include('<meta property="article:published_time" content="2025-01-02T10:00:00+00:00">')
      expect(html).to include('<meta property="article:modified_time" content="2025-02-03T09:00:00+00:00">')
      expect(html).to include('<meta property="og:image" content="https://example.com/assets/images/a.png">')
      expect(html).to include('<meta name="twitter:image" content="https://example.com/assets/images/a.png">')
      expect(html).to include('<meta name="twitter:card" content="summary_large_image">')
      expect(html).to include('<meta name="twitter:title" content="Hello &amp; &lt;b&gt;">')
      ld = json_ld(html)
      expect(ld["image"]).to eq("https://example.com/assets/images/a.png")
      expect(ld["mainEntityOfPage"]).to eq("@type" => "WebPage", "@id" => "https://example.com/blog/a/")
      expect(ld["dateModified"]).to eq("2025-02-03T09:00:00+00:00")
    end
  end

  it "has no image tags and a summary card without an image" do
    ThemeSite.build(config: cfg, posts: { "2025-01-02-a.md" => post }) do |site|
      html = site.read("blog/a/index.html")
      expect(html).not_to include("og:image")
      expect(html).to include('<meta name="twitter:card" content="summary">')
      expect(html).not_to include("article:modified_time")
      expect(json_ld(html)).not_to have_key("image")
    end
  end

  it "falls back to seo.image from generic.yml, and keeps full URLs" do
    generic = File.read(File.join(ThemeSite::ROOT, "_data/generic.yml")).sub('image: ""', 'image: "/assets/images/social.png"')
    ThemeSite.build(config: cfg, posts: { "2025-01-02-a.md" => post("image: https://cdn.test/x.png"), "2025-01-03-b.md" => post },
                    data: { "generic.yml" => generic }) do |site|
      expect(site.read("blog/a/index.html")).to include('og:image" content="https://cdn.test/x.png"')
      expect(site.read("blog/b/index.html")).to include('og:image" content="https://example.com/assets/images/social.png"')
      expect(site.read("index.html")).to include('og:type" content="website"')
    end
  end
end

RSpec.describe "Post accessibility structure" do
  it "uses only <li> inside the tag list and an h2 for related posts" do
    one = "---\nlayout: blog/post\ntitle: A\ndate: 2025-01-01 10:00:00 +0000\ntags: [x, y]\n---\nB\n"
    two = one.sub("title: A", "title: B").sub("2025-01-01", "2025-01-02")
    ThemeSite.build(config: "timezone: UTC", posts: { "2025-01-01-a.md" => one, "2025-01-02-b.md" => two }) do |site|
      html = site.read("blog/a/index.html")
      list = html[%r{<ul class="post-tags">.*?</ul>}m]
      expect(list.gsub(%r{<li\b.*?</li>}m, "").gsub(/\s+/, "")).to eq('<ulclass="post-tags"></ul>')
      expect(html).to include('<h2 class="related-posts-title">')
      expect(html).not_to include("<h3")
    end
  end
end
