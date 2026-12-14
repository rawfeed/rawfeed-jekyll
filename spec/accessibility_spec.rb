# frozen_string_literal: true

require "spec_helper"
require_relative "support/theme_site"

RSpec.describe "Accessibility" do
  let(:root) { ThemeSite::ROOT }

  it "has a skip link, a focusable main landmark and named controls" do
    ThemeSite.build do |site|
      html = site.read("index.html")
      expect(html).to include('<a class="skip-link" href="#main-content">Skip to content</a>')
      expect(html).to include('<main class="content" id="main-content" tabindex="-1">')
      expect(html).to match(/<button\s+type="button"\s+id="toggle-theme"[^>]*aria-label="Toggle light\/dark theme"[^>]*aria-pressed="false"/m)
      expect(html).to include('role="navigation" aria-label="Main menu"')
      expect(html).to match(/role="button" tabindex="0" aria-haspopup="dialog" aria-label="Open the avatar picture"/)
      expect(html).to match(/id="avatarModal"\s+tabindex="-1"\s+aria-label="Avatar"/m)
      expect(html).to include('<span class="theme-target-dark">[ blackout ]</span>', '<span class="theme-target-light">[ flashbang ]</span>')
    end
  end

  it "takes the texts from navbar.yml" do
    yaml = File.read(File.join(root, "_data/screen/navbar.yml"))
               .sub('skip_link: "Skip to content"', 'skip_link: "Pular para o conteúdo"')
               .sub('theme_toggle: "Toggle light/dark theme"', 'theme_toggle: "Alternar tema"')
    ThemeSite.build(data: { "screen/navbar.yml" => yaml }) do |site|
      html = site.read("index.html")
      expect(html).to include("Pular para o conteúdo</a>")
      expect(html).to include('aria-label="Alternar tema"')
    end
  end

  it "follows prefers-color-scheme when no theme is saved, before first paint" do
    js = File.read(File.join(root, "assets/js/theme_load.js"))
    expect(js).to include("prefers-color-scheme: dark")
    expect(js).to include("getItem('theme')")
    expect(js).not_to include("setItem") # the system choice is never saved
    ThemeSite.build do |site|
      expect(site.read("index.html")).to match(%r{theme_load\.js"></script>.*assets/css/style\.css}m)
    end
  end

  it "keeps the theme logic and the giscus sync in default.js" do
    js = File.read(File.join(root, "assets/js/default.js"))
    expect(js).to include("prefers-color-scheme: dark")
    expect(js).to include("prefers-reduced-motion: reduce")
    expect(js).to include("event.origin !== 'https://giscus.app'")
    expect(js).to include("dataset.themeLight")
  end

  it "turns motion off for reduced-motion visitors" do
    ThemeSite.build do |site|
      css = site.read("assets/css/style.css")
      expect(css).to include("@media(prefers-reduced-motion: reduce)")
      expect(css).to include("animation-duration:.01ms !important")
      expect(css).to include(".skip-link:focus{top:8px}")
    end
  end

  it "passes the giscus light and dark themes to the page" do
    blog = File.read(File.join(root, "_data/screen/blog.yml"))
               .sub('repo: ""', 'repo: "a/b"').sub('category_id: ""', 'category_id: "DIC_x"')
    post = "---\nlayout: blog/post\ntitle: T\ndate: 2025-01-02\ntags: [x]\n---\nB\n"
    old = ENV["JEKYLL_ENV"]
    ENV["JEKYLL_ENV"] = "production" # comments are rendered only in production builds
    ThemeSite.build(config: "timezone: UTC", data: { "screen/blog.yml" => blog }, posts: { "2025-01-02-a.md" => post }) do |site|
      html = site.read("blog/a/index.html")
      expect(html).to include('id="giscus" class="row comments" data-theme-light="noborder_light" data-theme-dark="noborder_gray"')
    end
  ensure
    ENV["JEKYLL_ENV"] = old
  end
end
