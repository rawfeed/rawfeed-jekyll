# frozen_string_literal: true

require "spec_helper"
require_relative "support/theme_site"

RSpec.describe "Fonts, icons and CSP" do
  def build(config: "", font: nil, env: nil)
    data = {}
    if font
      generic = File.read(File.join(ThemeSite::ROOT, "_data/generic.yml")).sub(/^(\s*style:).*$/, "\\1 #{font.to_json}")
      data["generic.yml"] = generic
    end
    old = ENV["JEKYLL_ENV"]
    ENV["JEKYLL_ENV"] = env if env
    ThemeSite.build(config: config, data: data) { |site| yield site }
  ensure
    ENV["JEKYLL_ENV"] = old
  end

  def external_hosts(html)
    html.scan(%r{(?:href|src)="(https?://[^"]+)"}).flatten.map { |u| URI(u).host }.uniq
  end

  it "loads no external font or icon stylesheet" do
    build(env: "production") do |site|
      html = site.read("index.html")
      expect(html).not_to match(/<link[^>]*(googleapis|gstatic|cdnjs|font-awesome)/)
      expect(external_hosts(html) & %w[fonts.googleapis.com fonts.gstatic.com cdnjs.cloudflare.com]).to be_empty
      csp = html[/Content-Security-Policy" content="([^"]*)"/m, 1]
      style = csp[/style-src[^;]*/]
      font = csp[/font-src[^;]*/]
      expect(style + font).not_to match(/fonts\.googleapis|fonts\.gstatic|cdnjs/)
      expect(csp).to match(/font-src 'self'\s+data:/)
    end
  end

  it "loads only the chosen font family (plus SUSE Mono)" do
    build(font: "'Ubuntu', sans-serif") do |site|
      html = site.read("blog/index.html")
      expect(html).to include("/assets/fonts/ubuntu/ubuntu.css")
      expect(html).to include("/assets/fonts/suse-mono/suse-mono.css")
      expect(html).not_to match(%r{fonts/(jetbrains-mono|roboto-mono|open-sans)/})
      expect(html).not_to include("fonts/inconsolata")
    end
  end

  it "loads no family stylesheet with the default monospace" do
    build do |site|
      html = site.read("blog/index.html")
      expect(html.scan(%r{/assets/fonts/[a-z-]+/[a-z-]+\.css})).to eq(["/assets/fonts/suse-mono/suse-mono.css"])
    end
  end

  it "ships font files that every @font-face points to, with a license per family" do
    Dir.glob(File.join(ThemeSite::ROOT, "assets/fonts/*/*.css")).each do |css|
      dir = File.dirname(css)
      File.read(css).scan(/url\(([^)]+)\)/).flatten.each do |file|
        expect(File.exist?(File.join(dir, file))).to be(true), "#{css} points to missing #{file}"
      end
      expect(Dir.glob(File.join(dir, "{OFL,UFL}.txt"))).not_to be_empty
    end
  end

  it "keeps the Font Awesome class names working with local SVG masks" do
    build do |site|
      css = site.read("assets/css/style.css")
      %w[sun moon clipboard check xmark language earth-americas].each do |name|
        expect(css).to include(".fa-solid.fa-#{name}{")
      end
      expect(css).not_to include("fa-solid-900")
    end
    used = Dir.glob(File.join(ThemeSite::ROOT, "{_includes,_layouts,assets/js}/**/*.{html,js}"))
              .flat_map { |f| File.read(f).scan(/\bfa-(?!solid\b)[a-z0-9-]+/) }.uniq
    expect(used.map { |c| c.delete_prefix("fa-") } - %w[sun moon clipboard check xmark language earth-americas]).to be_empty
  end
end
