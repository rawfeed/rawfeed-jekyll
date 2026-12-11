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

RSpec.describe "Archive and categories when the blog is off" do
  let(:pages) do
    {
      "archive.md" => "---\nlayout: blog/archive\narchive_by: year\ntitle: archive\norder: 8\nin_menu: true\npermalink: /archive/\n---\n",
      "categories.md" => "---\nlayout: blog/archive\narchive_by: category\ntitle: categories\norder: 9\nin_menu: true\npermalink: /categories/\n---\n"
    }
  end

  it "builds them when the blog index is published" do
    ThemeSite.build(config: "timezone: UTC", pages: pages) do |site|
      expect(File).to exist(File.join(site.dest, "archive/index.html"))
      expect(File).to exist(File.join(site.dest, "categories/index.html"))
    end
  end

  it "does not build or list them when the blog index is unpublished" do
    # `exclude` has the same effect as `blog:disable`: no page with layout blog/index is read.
    ThemeSite.build(config: "timezone: UTC\nexclude: [blog/index.md]", pages: pages) do |site|
      expect(File).not_to exist(File.join(site.dest, "archive/index.html"))
      expect(File).not_to exist(File.join(site.dest, "categories/index.html"))
      home = site.read("index.html")
      expect(home).not_to include('href="/archive/"')
      expect(home).not_to include('href="/categories/"')
    end
  end
end

RSpec.describe "Archive lists have no bullets" do
  it "turns off the markdown disc on the year index, category index and post lists" do
    ThemeSite.build do |site|
      css = site.read("assets/css/style.css")
      expect(css).to match(/\.archive li(,[^{]*)?\{[^}]*list-style:\s*none\s*!important/)
      expect(css).to match(/\.archive__index-item[^{]*\{[^}]*list-style:\s*none\s*!important/)
    end
  end
end
