# frozen_string_literal: true

require "spec_helper"
require "json"
require_relative "support/theme_site"

RSpec.describe "Analytics providers" do
  def head_yml(extra)
    yaml = File.read(File.join(ThemeSite::ROOT, "_data/screen/head.yml"))
    extra.each do |provider, values|
      values.each do |key, value|
        yaml = yaml.sub(/(  #{provider}:\n(?:    .*\n)*?    #{key}:) .*$/, "\\1 #{value.to_json}")
      end
    end
    yaml
  end

  def build(data = {}, env: "production", cfg: "url: \"https://example.com\"")
    old = ENV["JEKYLL_ENV"]
    ENV["JEKYLL_ENV"] = env
    ThemeSite.build(config: cfg, data: data) { |site| yield site.read("index.html") }
  ensure
    ENV["JEKYLL_ENV"] = old
  end

  def items(html)
    JSON.parse(CGI.unescapeHTML(html[/data-items="([^"]*)"/, 1]))
  end

  def csp(html, directive)
    html[/Content-Security-Policy" content="([^"]*)"/m, 1][/#{directive}[^;]*/].split.drop(1)
  end

  it "loads nothing by default" do
    build do |html|
      expect(html).not_to match(/analytics_loader|consent\.js|plausible|umami|goatcounter/)
    end
  end

  it "loads nothing in development even when enabled" do
    data = { "screen/head.yml" => head_yml("plausible" => { "enable" => true, "domain" => "example.com" }).sub(/plausible:\n    enable: false/, "plausible:\n    enable: true") }
    build(data, env: "development") { |html| expect(html).not_to include("plausible") }
  end

  it "adds Plausible and its host to the CSP" do
    yaml = head_yml("plausible" => { "domain" => "example.com" }).sub(/plausible:\n    enable: false/, "plausible:\n    enable: true")
    build({ "screen/head.yml" => yaml }) do |html|
      expect(items(html)).to eq([{ "src" => "https://plausible.io/js/script.js", "attrs" => { "data-domain" => "example.com", "defer" => "" } }])
      expect(csp(html, "script-src")).to include("https://plausible.io")
      expect(csp(html, "connect-src")).to include("https://plausible.io")
      expect(csp(html, "script-src")).not_to include("'unsafe-inline'")
    end
  end

  it "adds Umami with a self-hosted host and GoatCounter from its code" do
    yaml = head_yml("umami" => { "website_id" => "abc-123", "host" => "https://stats.example.org" },
                    "goatcounter" => { "code" => "My Site" })
    yaml = yaml.sub(/umami:\n    enable: false/, "umami:\n    enable: true").sub(/goatcounter:\n    enable: false/, "goatcounter:\n    enable: true")
    build({ "screen/head.yml" => yaml }) do |html|
      list = items(html)
      expect(list[0]).to eq("src" => "https://stats.example.org/script.js", "attrs" => { "data-website-id" => "abc-123", "defer" => "" })
      expect(list[1]).to eq("src" => "https://gc.zgo.at/count.js", "attrs" => { "data-goatcounter" => "https://my-site.goatcounter.com/count", "async" => "" })
      expect(csp(html, "script-src")).to include("https://stats.example.org", "https://gc.zgo.at")
      expect(csp(html, "connect-src")).to include("https://stats.example.org", "https://my-site.goatcounter.com")
    end
  end

  it "ignores a host that could add something to the CSP" do
    ["https://evil.test; script-src *", "http://plain.test", "https://a.test, https://b.test", "javascript:x"].each do |host|
      yaml = head_yml("umami" => { "website_id" => "id", "host" => host }).sub(/umami:\n    enable: false/, "umami:\n    enable: true")
      build({ "screen/head.yml" => yaml }) do |html|
        expect(html).not_to include("analytics_loader")
        expect(html).not_to match(/evil\.test|plain\.test|a\.test/)
      end
    end
  end

  it "keeps Google Analytics working through the loader" do
    yaml = File.read(File.join(ThemeSite::ROOT, "_data/screen/head.yml")).sub(/analytics:\n      enable: false\n      id: ""/, "analytics:\n      enable: true\n      id: \"G-TEST123\"")
    build({ "screen/head.yml" => yaml }, cfg: "url: \"https://example.com/\"") do |html|
      expect(items(html)).to eq([{ "src" => "/assets/js/analytics.js", "attrs" => { "data-id" => "G-TEST123", "data-domain" => "example.com" } }])
      expect(csp(html, "script-src")).to include("https://www.googletagmanager.com")
    end
  end

  it "waits for consent when the banner is on: no script tag, only data" do
    yaml = head_yml("plausible" => { "domain" => "example.com" }).sub(/plausible:\n    enable: false/, "plausible:\n    enable: true")
    footer = File.read(File.join(ThemeSite::ROOT, "_data/screen/footer.yml")).sub("consent:\n    enable: false", "consent:\n    enable: true")
    build({ "screen/head.yml" => yaml, "screen/footer.yml" => footer }) do |html|
      expect(html).to include('<script type="application/json" id="analytics-items">')
      expect(html).to match(%r{<script\s+src="/assets/js/consent\.js"\s+data-title="This site uses analytics to count visits\."})
      expect(html).not_to include("analytics_loader")
      expect(html).not_to match(%r{<script[^>]*src="https://plausible})
    end
  end

  it "ships a consent script that loads only after Accept and keeps the choice" do
    js = File.read(File.join(ThemeSite::ROOT, "assets/js/consent.js"))
    expect(js).to include("'rawfeed-consent'", "'granted'", "'denied'")
    expect(js).to match(/saved === 'granted'\) \{ load\(\); return; \}/)
    expect(js).to match(/saved === 'denied'\) return;/)
  end
end
