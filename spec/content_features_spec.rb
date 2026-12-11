# frozen_string_literal: true

require "spec_helper"
require_relative "support/theme_site"

RSpec.describe Rawfeed::GithubAlerts do
  it "converts each marker into an alert box" do
    html = "<blockquote>\n  <p>[!WARNING]\nCareful <code>x</code></p>\n\n  <p>More</p>\n</blockquote>"
    out = described_class.convert(html)
    expect(out).to include('<div class="alert alert-warning markdown-alert markdown-alert-warning" role="note">')
    expect(out).to include('<p class="markdown-alert-title">Warning</p><p>Careful <code>x</code></p>')
    expect(out).to include("<p>More</p>")
    expect(out).not_to include("blockquote")
    expect(out).not_to include("[!WARNING]")
  end

  it "handles a marker alone on its line and every type" do
    described_class::TYPES.each_key do |type|
      out = described_class.convert("<blockquote>\n  <p>[!#{type}]<br />\nText</p>\n</blockquote>")
      expect(out).to include("markdown-alert-#{described_class::TYPES[type][0]}")
      expect(out).to include("<p>Text</p>")
    end
  end

  it "uses translated titles and escapes them" do
    out = described_class.convert("<blockquote><p>[!NOTE]\nx</p></blockquote>", "note" => "Nota <b>")
    expect(out).to include('markdown-alert-title">Nota &lt;b&gt;</p>')
  end

  it "leaves other blockquotes alone" do
    html = "<blockquote>\n  <p>[!UNKNOWN]\nx</p>\n</blockquote><blockquote><p>plain</p></blockquote>"
    expect(described_class.convert(html)).to eq(html)
  end
end

RSpec.describe "Content features in a built site" do
  let(:post) do
    "---\nlayout: blog/post\ntitle: T\ndate: 2025-01-02 10:00:00 +0000\ntags: [x]\n---\n" \
      "## Section one\n\n> [!NOTE]\n> Remember this.\n\n> A normal quote.\n\n```ruby\nputs 1\n```\n"
  end

  def generic(extra)
    File.read(File.join(ThemeSite::ROOT, "_data/generic.yml")).sub(/^content:\n.*?\n\n/m) do |block|
      extra.reduce(block) { |text, (key, value)| text.sub(/#{key}: (true|false)/, "#{key}: #{value}") }
    end
  end

  it "changes nothing by default" do
    ThemeSite.build(config: "timezone: UTC", posts: { "2025-01-02-a.md" => post }) do |site|
      html = site.read("blog/a/index.html")
      expect(html).to include("[!NOTE]")
      expect(html).not_to include("markdown-alert\"")
      expect(html).not_to include("data-heading-anchors")
      expect(html).to include('data-copy-label="Copy code"')
    end
  end

  it "turns alerts and heading anchors on from generic.yml" do
    data = { "generic.yml" => generic("github_alerts" => true, "heading_anchors" => true) }
    ThemeSite.build(config: "timezone: UTC", posts: { "2025-01-02-a.md" => post }, data: data) do |site|
      html = site.read("blog/a/index.html")
      expect(html).to include('role="note"')
      expect(html).to include("Remember this.")
      expect(html).not_to include("[!NOTE]")
      expect(html).to include("<blockquote>") # the normal quote stays
      expect(html).to include('data-heading-anchors="Link to this section"')
      expect(html).to include('id="section-one"')
    end
  end

  it "takes alert titles from blog.yml per language" do
    blog = File.read(File.join(ThemeSite::ROOT, "_data/screen/blog.yml")).sub('note: "Note"', 'note: "Nota"')
    data = { "generic.yml" => generic("github_alerts" => true), "screen/blog.yml" => blog }
    ThemeSite.build(config: "timezone: UTC", posts: { "2025-01-02-a.md" => post }, data: data) do |site|
      expect(site.read("blog/a/index.html")).to include('markdown-alert-title">Nota</p>')
    end
  end

  it "has print styles that hide navigation and comments and show link addresses" do
    ThemeSite.build do |site|
      css = site.read("assets/css/style.css")
      print_css = css.scan(/@media print\{.*?(?=@media|\z)/m).join
      expect(print_css).to include(".navigation")
      expect(print_css).to include(".comments")
      expect(print_css).to include('attr(href)')
    end
  end

  it "ships the heading anchor script in default.js" do
    js = File.read(File.join(ThemeSite::ROOT, "assets/js/default.js"))
    expect(js).to include("document.body.dataset.headingAnchors")
    expect(js).to include("document.body.dataset.copyLabel")
  end
end
