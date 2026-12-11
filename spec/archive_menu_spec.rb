# frozen_string_literal: true

require "spec_helper"
require_relative "support/theme_site"

RSpec.describe "Archive and categories in the weblog menu" do
  def page_md(layout, title, by)
    "---\nlayout: #{layout}\narchive_by: #{by}\ntitle: \"#{title}\"\norder: 8\nemoji: X\nin_menu: true\npermalink: /#{title}/\n---\n"
  end

  def menu(html)
    html[%r{<div class="col-sm d-flex justify-content-center menu".*?<!-- row menu -->}m]
  end

  it "lists them inside the weblog submenu, not in the root menu" do
    post = "---\nlayout: blog/post\ntitle: P\ndate: 2025-01-02 10:00:00 +0000\ncategories: [c]\n---\nx\n"
    pages = { "archive.md" => page_md("blog/archive", "archive", "year"), "categories.md" => page_md("blog/archive", "categories", "category") }
    ThemeSite.build(config: "timezone: UTC", posts: { "2025-01-02-p.md" => post }, pages: pages) do |site|
      home = menu(site.read("index.html"))
      expect(home).not_to include('href="/archive/"')
      expect(home).not_to include('href="/categories/"')

      %w[archive/index.html categories/index.html blog/p/index.html].each do |file|
        html = menu(site.read(file))
        expect(html).to include("weblog").or include("blog")
        expect(html).to include('href="/archive/"'), file
        expect(html).to include('href="/categories/"'), file
        expect(html.index('href="/archive/"')).to be < html.index("feed")
      end
      expect(menu(site.read("archive/index.html"))).to match(%r{menu-active" href="/archive/"})
    end
  end
end
