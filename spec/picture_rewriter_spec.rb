# frozen_string_literal: true

require "spec_helper"
require "tmpdir"
require "fileutils"

RSpec.describe Rawfeed::Build::PictureRewriter do
  around do |example|
    Dir.mktmpdir("rawfeed-picture") do |dir|
      @build = File.join(dir, "_site")
      FileUtils.mkdir_p(File.join(@build, "assets/images"))
      example.run
    end
  end

  def touch(*names)
    names.each { |name| File.write(File.join(@build, name), "x") }
  end

  def rewrite(html, baseurl: "", file: "index.html")
    described_class.rewrite_html(html, file: File.join(@build, file), build_dir: @build, baseurl: baseurl)
  end

  it "wraps an image that has AVIF and WebP copies, keeping every attribute" do
    touch("assets/images/a.jpg", "assets/images/a.avif", "assets/images/a.webp")
    html = '<p><img class="x y" src="/assets/images/a.jpg" alt="A &amp; B" style="width:50%" loading="lazy"></p>'
    result, count = rewrite(html)
    expect(count).to eq(1)
    expect(result).to eq(
      '<p><picture><source type="image/avif" srcset="/assets/images/a.avif">' \
      '<source type="image/webp" srcset="/assets/images/a.webp">' \
      '<img class="x y" src="/assets/images/a.jpg" alt="A &amp; B" style="width:50%" loading="lazy"></picture></p>'
    )
  end

  it "uses only the formats that exist" do
    touch("assets/images/a.png", "assets/images/a.webp")
    result, = rewrite('<img src="/assets/images/a.png" alt="">')
    expect(result).to include('type="image/webp"')
    expect(result).not_to include("image/avif")
  end

  it "changes nothing when there are no copies (no ImageMagick)" do
    touch("assets/images/a.jpg")
    html = '<img src="/assets/images/a.jpg" alt="">'
    expect(rewrite(html)).to eq([html, 0])
  end

  it "honors baseurl and relative paths" do
    touch("assets/images/a.jpg", "assets/images/a.webp")
    result, count = rewrite('<img src="/site/assets/images/a.jpg">', baseurl: "/site")
    expect(count).to eq(1)
    expect(result).to include('srcset="/site/assets/images/a.webp"')
    result, count = rewrite('<img src="assets/images/a.jpg">')
    expect(count).to eq(1)
    expect(result).to include('srcset="assets/images/a.webp"')
  end

  it "skips external images, images with srcset, svg and unknown files" do
    touch("assets/images/a.jpg", "assets/images/a.webp")
    ['<img src="https://example.com/assets/images/a.jpg">', '<img src="//cdn.test/a.jpg">',
     '<img src="/assets/images/a.jpg" srcset="/assets/images/a.jpg 1x">',
     '<img src="/assets/images/a.svg">', '<img src="/assets/images/missing.jpg">',
     '<img src="/../outside.jpg">'].each do |html|
      expect(rewrite(html)).to eq([html, 0])
    end
  end

  it "leaves code samples, scripts, comments and existing pictures alone" do
    touch("assets/images/a.jpg", "assets/images/a.webp")
    img = '<img src="/assets/images/a.jpg">'
    html = "<pre><code>#{img}</code></pre><!-- #{img} --><script>var s = '#{img}'</script>" \
           "<picture><source srcset=\"x.webp\">#{img}</picture>"
    expect(rewrite(html)).to eq([html, 0])
  end

  it "is idempotent" do
    touch("assets/images/a.jpg", "assets/images/a.webp")
    once, = rewrite('<img src="/assets/images/a.jpg">')
    expect(rewrite(once)).to eq([once, 0])
  end

  it "rewrites the files of a build folder and returns the count" do
    touch("assets/images/a.jpg", "assets/images/a.webp")
    File.write(File.join(@build, "index.html"), '<img src="/assets/images/a.jpg">')
    expect(described_class.rewrite_site(build_dir: @build)).to eq(1)
    expect(File.read(File.join(@build, "index.html"))).to start_with("<picture>")
  end
end
