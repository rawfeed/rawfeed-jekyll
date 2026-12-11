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
      expect(html).to match(/class="dt-modified"\s+datetime="2025-03-04T11:00:00\+00:00"/)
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

RSpec.describe "Licenses page title" do
  it "keeps the case after the first letter" do
    page = "---\nlayout: licenses\ntitle: \"third-party GitHub licenses\"\npermalink: /lic/\n---\nx\n"
    ThemeSite.build(files: { "lic.md" => page }) do |site|
      expect(site.read("lic/index.html")).to include("Third-party GitHub licenses</h1>")
    end
  end
end
