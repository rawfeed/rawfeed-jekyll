# frozen_string_literal: true

require "spec_helper"
require_relative "support/theme_site"

RSpec.describe "Markdown helpers" do
  def article(body, front: "")
    post = "---\nlayout: blog/post\ntitle: T\ndate: 2025-01-02 10:00:00 +0000\n#{front}tags: [x]\n---\n#{body}\n"
    ThemeSite.build(config: "timezone: UTC", posts: { "2025-01-02-a.md" => post }) do |site|
      yield site.read("blog/a/index.html")[%r{<div class="post-content.*?</div>\s*(?=<div class="row post-tags"|<div class="row post-modified")}m]
    end
  end

  it "alert: wraps markdown in a Bootstrap alert, info by default" do
    article(%({% include markdown/alert content="**Careful**" %}\n\n{% include markdown/alert type="danger" content="Stop" %})) do |html|
      expect(html).to include('<div class="alert alert-info">')
      expect(html).to include("<strong>Careful</strong>")
      expect(html).to include('<div class="alert alert-danger">')
    end
  end

  it "chart: writes data attributes and a self-hosted loader (no inline script)" do
    article(%({% include markdown/chart type="bar" labels="A,B" data="1,2" label="Sales 2025" color="#3c7052" %})) do |html|
      expect(html).to include('id="chart-sales-2025"')
      expect(html).to include('data-type="bar"', 'data-labels="A,B"', 'data-data="1,2"', 'data-color="#3c7052"')
      expect(html).to match(%r{<script src="/assets/js/chart-loader\.js" data-src="/assets/vendors/chartjs-4\.6\.3/chart\.umd\.js" defer(="")?></script>})
      expect(html).not_to match(/<script>/)
    end
  end

  it "details and tabs: write the marker elements the theme JavaScript looks for" do
    article(%({% include markdown/details summary="More" %}\nHidden\n{% include markdown/enddetails %}\n\n{% include markdown/tabs %}\nT\n{% include markdown/endtabs %})) do |html|
      expect(html).to include('<div id="details-start" class="details-start" data-summary="More"></div>')
      expect(html).to include('<div class="details-end"></div>')
      expect(html).to include('<div id="tabs-start" class="tabs-start" aria-hidden="true"></div>')
      expect(html).to include('<div class="tabs-end" aria-hidden="true"></div>')
    end
  end

  it "details: escapes the summary" do
    article(%({% include markdown/details summary='a "b" <i>' %})) do |html|
      expect(html).to include('data-summary="a &quot;b&quot; &lt;i&gt;"')
    end
  end

  it "video: titled iframe and a no-script link" do
    article(%({% include markdown/video title="Demo & more" url="https://www.youtube.com/embed/abc" %})) do |html|
      expect(html).to include('<iframe src="https://www.youtube.com/embed/abc" title="Demo &amp; more"')
      expect(html).to include("<noscript>")
      expect(html).to include('referrerpolicy="strict-origin-when-cross-origin"')
    end
  end

  it "socials: lists the links of socials.yml and aligns the line" do
    article(%({% include markdown/socials pos="right" %})) do |html|
      expect(html).to include("justify-content-end")
      expect(html.scan('class="socials-link"').size).to be >= 1
      expect(html).to include('target="_blank" rel="noopener noreferrer"')
    end
  end

  it "image: figure, caption, alignment and the frame" do
    article(%({% include markdown/image src="/a.png" title="A" caption="Cap" width="300" align="left" border-color="#111" %})) do |html|
      expect(html).to include('class="img-include-wrapper img-include-align-left"')
      expect(html).to include("width: 300px;")
      expect(html).to include("<figcaption class=\"img-include-caption\">Cap</figcaption>")
      expect(html).to include("border: 1px solid #111")
    end
  end

  it "datelang: prints the date with the month names of the page" do
    article(%({% datelang date:"2025-01-31" format:"%d/%b/%Y" %})) do |html|
      expect(html).to include("31/Jan/2025")
    end
  end

  it "with_class and reading_time filters" do
    article(%({{ "hi" | with_class: 'a"b' }} {{ page.content | reading_time }})) do |html|
      expect(html).to include('<span class="a&quot;b">hi</span>')
      expect(html).to match(/Read this post in less than 1 minute/)
    end
  end
end

RSpec.describe Rawfeed::ReadingTimeFilter do
  let(:filter) { Class.new { include Rawfeed::ReadingTimeFilter }.new }

  it "rounds down to whole minutes and says 'less than 1' below one" do
    allow(Jekyll).to receive(:sites).and_return([])
    expect(filter.reading_time("word " * 100)).to eq("Read this post in less than 1 minute")
    expect(filter.reading_time("word " * 180)).to eq("Read this post in 1 minute")
    expect(filter.reading_time("word " * 400)).to eq("Read this post in 2 minutes")
  end
end

RSpec.describe Rawfeed::AddClassHtml do
  let(:filter) { Class.new { include Rawfeed::AddClassHtml }.new }

  it "returns blank input unchanged and escapes the class name" do
    expect(filter.with_class("  ", "x")).to eq("  ")
    expect(filter.with_class("<b>x</b>", "a b")).to eq('<span class="a b"><b>x</b></span>')
  end
end
