# frozen_string_literal: true

require "spec_helper"
require_relative "support/theme_site"

RSpec.describe "robots.txt" do
  it "builds the Sitemap line from url and baseurl" do
    ThemeSite.build(config: "url: \"https://example.com\"\nbaseurl: \"/blog-site\"") do |site|
      expect(site.read("robots.txt")).to include("Sitemap: https://example.com/blog-site/sitemap.xml")
    end
  end

  it "has no Sitemap line when url is empty" do
    ThemeSite.build do |site|
      expect(site.read("robots.txt")).not_to include("Sitemap:")
    end
  end

  it "lets crawlers fetch the assets and the feed, and has no per-page Allow lines" do
    ThemeSite.build(config: "url: \"https://example.com\"") do |site|
      robots = site.read("robots.txt")
      expect(robots).to include("Allow: /\n")
      expect(robots).not_to match(%r{Disallow: /(assets|feed\.xml)})
      expect(robots.scan(/^Allow:/).size).to eq(1)
      expect(robots).not_to include("your_website_URL")
      expect(robots).to include("Disallow: /404.html")
    end
  end
end
