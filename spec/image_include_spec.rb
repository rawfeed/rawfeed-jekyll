# frozen_string_literal: true

require "spec_helper"
require_relative "support/theme_site"

RSpec.describe "markdown/image include and theme images" do
  def post(body)
    "---\nlayout: blog/post\ntitle: T\ndate: 2025-01-02 10:00:00 +0000\ntags: [x]\n---\n#{body}\n"
  end

  def imgs(html)
    html[%r{<article.*?</article>}m].scan(/<img\b[^>]*>/m).map { |t| t.gsub(/\s+/, " ") }
  end

  it "is lazy and async by default" do
    ThemeSite.build(config: "timezone: UTC", posts: { "2025-01-02-a.md" => post('{% include markdown/image src="/a.png" title="A" %}') }) do |site|
      tag = imgs(site.read("blog/a/index.html")).first
      expect(tag).to include('src="/a.png" loading="lazy" decoding="async"')
      expect(tag).not_to match(/\swidth=|\sheight=|fetchpriority/)
    end
  end

  it "accepts width, height, loading, decoding and fetchpriority in every alignment" do
    body = %w[left right center].map do |align|
      %({% include markdown/image src="/#{align}.png" align="#{align}" img_width="640" img_height="480" fetchpriority="high" %})
    end.join("\n\n") + %(\n\n{% include markdown/image src="/eager.png" loading="eager" decoding="sync" fetchpriority="low" %})
    ThemeSite.build(config: "timezone: UTC", posts: { "2025-01-02-a.md" => post(body) }) do |site|
      tags = imgs(site.read("blog/a/index.html"))
      expect(tags.size).to eq(4)
      tags[0..2].each do |tag|
        expect(tag).to include('loading="eager" decoding="async" width="640" height="480" fetchpriority="high"')
      end
      expect(tags[3]).to include('loading="eager" decoding="sync" fetchpriority="low"')
    end
  end

  it "ignores invalid values" do
    ThemeSite.build(config: "timezone: UTC", posts: { "2025-01-02-a.md" => post('{% include markdown/image src="/a.png" loading="x" decoding="y" fetchpriority="z" %}') }) do |site|
      tag = imgs(site.read("blog/a/index.html")).first
      expect(tag).to include('loading="lazy" decoding="async"')
      expect(tag).not_to include("fetchpriority")
    end
  end

  it "escapes the dimensions" do
    ThemeSite.build(config: "timezone: UTC", posts: { "2025-01-02-a.md" => post('{% include markdown/image src="/a.png" img_width=\'1" onload="x\' %}') }) do |site|
      expect(site.read("blog/a/index.html")).not_to include('onload="x"')
    end
  end

  it "adds loading hints to the theme images" do
    pixel = "---\nlayout: pixels/post\ntitle: Luffy\npublished: true\nimage:\n  path: /assets/images/pixels/luffy.jpg\n" \
            "date: 2025-10-15 14:11:04 +0000\n---\n"
    ThemeSite.build(files: { "_pixels/2025-10-15-luffy.md" => pixel }) do |site|
      home = site.read("index.html")
      expect(home).to match(/id="avatarImgLight"\s+decoding="async"/)
      expect(home.scan(/class="avatar-img(?: avatar-hexagon)?"\s+src="[^"]*back[^"]*"\s+loading="lazy"\s+decoding="async"/).size).to eq(2)
      expect(site.read("pixels/index.html")).to match(/<img src="[^"]*luffy[^"]*" alt="[^"]*" decoding="async">/)
      expect(site.read("pixels/luffy/index.html")).to include('decoding="async" fetchpriority="high"')
    end
  end
end
