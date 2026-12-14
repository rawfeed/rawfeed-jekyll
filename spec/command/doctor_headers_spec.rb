# frozen_string_literal: true

require "spec_helper"
require "tmpdir"
require "fileutils"

RSpec.describe Rawfeed::Doctor do
  around do |example|
    Dir.mktmpdir("rawfeed-doctor") do |dir|
      @root = dir
      example.run
    end
  end

  def write(path, content)
    full = File.join(@root, path)
    FileUtils.mkdir_p(File.dirname(full))
    File.write(full, content)
  end

  def findings(area = nil)
    list = described_class.check(@root)
    area ? list.select { |f| f.area == area } : list
  end

  def levels(area)
    findings(area).map(&:level)
  end

  it "stops when there is no _config.yml" do
    expect(findings.map(&:level)).to eq([:error])
  end

  it "reports a YAML syntax error" do
    write("_config.yml", "url: [unclosed\n")
    expect(findings.first.message).to include("not valid YAML")
  end

  describe "url and baseurl" do
    it "accepts a clean pair" do
      write("_config.yml", "url: https://example.com\nbaseurl: /docs\n")
      expect(levels("url")).to eq([:ok])
      expect(levels("baseurl")).to eq([:ok])
    end

    it "warns about an empty or http url and rejects paths and trailing slashes" do
      write("_config.yml", "url: ''\nbaseurl: ''\n")
      expect(levels("url")).to eq([:warn])
      write("_config.yml", "url: http://example.com\n")
      expect(levels("url")).to eq([:warn])
      write("_config.yml", "url: https://example.com/\n")
      expect(levels("url")).to eq([:error])
      write("_config.yml", "url: https://example.com/blog\n")
      expect(levels("url")).to eq([:error])
    end

    it "rejects a baseurl without a leading slash or with a trailing one" do
      %w[docs /docs/ /].each do |value|
        write("_config.yml", "url: https://example.com\nbaseurl: #{value.to_json}\n")
        expect(levels("baseurl")).to eq([:error]), "baseurl #{value}"
      end
    end
  end

  describe "robots.txt and sitemap" do
    before { write("_config.yml", "url: https://example.com\nplugins: [jekyll-sitemap]\n") }

    it "flags the placeholder, a full block and blocked assets" do
      write("robots.txt", "User-agent: *\nSitemap: http://your_website_URL/sitemap.xml\n")
      expect(levels("robots")).to include(:error)
      write("robots.txt", "User-agent: *\nDisallow: /\n")
      expect(levels("robots")).to include(:error)
      write("robots.txt", "User-agent: *\nDisallow: /assets/js/\nSitemap: https://example.com/sitemap.xml\n")
      expect(levels("robots")).to eq(%i[ok warn])
    end

    it "accepts the theme robots.txt template" do
      FileUtils.cp(File.join(File.expand_path("../..", __dir__), "robots.txt"), File.join(@root, "robots.txt"))
      expect(levels("robots")).to eq([:ok])
    end

    it "warns when jekyll-sitemap is not a plugin or robots.txt is missing" do
      write("_config.yml", "url: https://example.com\n")
      expect(levels("sitemap")).to eq([:warn])
      expect(levels("robots")).to eq([:warn])
    end
  end

  describe "links" do
    before { write("_config.yml", "url: https://example.com\nbaseurl: /s\n") }

    it "asks for a build when _site/ is missing" do
      expect(findings("links").first.message).to include("rawfeed build")
    end

    it "finds internal links and images that point nowhere" do
      write("_site/index.html", <<~HTML)
        <a href="/s/about/">ok</a> <a href="/s/gone/">broken</a> <img src="/s/assets/a.png">
        <a href="https://other.test/x">external</a> <a href="#top">anchor</a> <a href="mailto:a@b.c">mail</a>
        <pre><a href="/s/in-code/">not a link</a></pre> <!-- <a href="/s/in-comment/"> -->
        <a href="/s/file.pdf?x=1#p">file</a>
      HTML
      write("_site/about/index.html", "<a href=\"../\">back</a>")
      write("_site/assets/a.png", "x")
      write("_site/file.pdf", "x")
      result = findings("links").first
      expect(result.level).to eq(:error)
      expect(result.message).to include("1 broken internal link", "index.html: /s/gone/")
      expect(result.message).not_to include("in-code")
    end

    it "is ok when every internal link exists" do
      write("_site/index.html", '<a href="/s/about/">a</a> <a href="/s/about.html">b</a>')
      write("_site/about/index.html", "x")
      write("_site/about.html", "x")
      expect(findings("links").map(&:level)).to eq([:ok])
    end
  end

  describe "contact form, comments and analytics" do
    before { write("_config.yml", "url: https://example.com\n") }

    it "is ok with the starter settings (everything off or not configured)" do
      expect(levels("contact")).to eq([:ok])
      expect(levels("comments")).to eq([:ok])
    end

    it "needs the site key and the Apps Script url when a captcha provider is set" do
      write("_data/screen/head.yml", "head:\n  captcha:\n    provider: turnstile\n    turnstile:\n      site_key: ''\n")
      expect(levels("contact")).to eq(%i[error error])
      write("_data/screen/head.yml", "head:\n  google:\n    apps_script:\n      url: https://script.google.com/x\n  captcha:\n    provider: turnstile\n    turnstile:\n      site_key: abc\n")
      expect(levels("contact")).to eq([:ok])
      write("_data/screen/head.yml", "head:\n  captcha:\n    provider: nope\n")
      expect(levels("contact")).to eq([:error])
    end

    it "warns about analytics enabled without an id" do
      write("_data/screen/head.yml", "head:\n  google:\n    analytics:\n      enable: true\n      id: ''\n")
      expect(levels("analytics")).to eq([:warn])
    end

    it "checks the comment provider settings" do
      write("_data/screen/blog.yml", "blog:\n  post:\n    comments:\n      provider: giscus\n      giscus:\n        repo: a/b\n")
      expect(findings("comments").first.message).to include("repo_id, category_id")
      write("_data/screen/blog.yml", "blog:\n  post:\n    comments:\n      provider: giscus\n      giscus:\n        repo: a/b\n        repo_id: R\n        category_id: C\n")
      expect(levels("comments")).to eq([:ok])
      write("_data/screen/blog.yml", "blog:\n  post:\n    comments:\n      provider: disqus\n      disqus:\n        shortname: ''\n")
      expect(levels("comments")).to eq([:warn])
      write("_data/screen/blog.yml", "blog:\n  post:\n    comments:\n      provider: x\n")
      expect(levels("comments")).to eq([:error])
    end
  end

  it "checks HTML, assets and SEO in the configured destination" do
    write("_config.yml", "url: https://example.com\ndestination: public\n")
    write("public/index.html", '<meta name="robots" content="index, follow"><p id="same"></p><p id="same"></p><img src="picture.png">')
    write("public/assets/site.css", "/*# sourceMappingURL=site.css.map */")
    results = described_class.check(@root, checks: %w[--html --assets --seo])
    expect(results.map { |finding| [finding.area, finding.level] }).to include(
      ["html", :error], ["assets", :warn], ["seo", :warn]
    )
    expect(results.select { |finding| finding.area == "html" }.map(&:message).join(" ")).to include(
      "duplicate ID same", "image missing alt"
    )
  end

  describe ".run" do
    it "exits with status 1 when there is an error and prints a summary" do
      write("_config.yml", "url: https://example.com/\n")
      expect { described_class.run([@root]) }.to output(/1 error\(s\)/).to_stdout.and raise_error(SystemExit) { |e| expect(e.status).to eq(1) }
    end

    it "does not exit on warnings only" do
      write("_config.yml", "url: ''\n")
      expect { described_class.run([@root]) }.to output(/0 error\(s\), \d+ warning/).to_stdout
    end
  end
end

RSpec.describe Rawfeed::Headers do
  around do |example|
    Dir.mktmpdir("rawfeed-headers") { |dir| Dir.chdir(dir) { example.run } }
  end

  it "has the headers that only work over HTTP, and no COEP unless asked" do
    names = described_class.headers.map(&:first)
    expect(names).to include("Strict-Transport-Security", "Cross-Origin-Opener-Policy", "Content-Security-Policy",
                             "X-Content-Type-Options", "Referrer-Policy", "Permissions-Policy")
    expect(names).not_to include("Cross-Origin-Embedder-Policy")
    expect(described_class.headers(coep: "require-corp")).to include(["Cross-Origin-Embedder-Policy", "require-corp"])
    expect(described_class.headers(preload: true).first.last).to end_with("; preload")
    expect(described_class.headers(frame_ancestors: "'none'")).to include(["Content-Security-Policy", "frame-ancestors 'none'"])
  end

  it "renders each target in its own syntax" do
    expect(described_class.render("netlify")).to match(%r{\A#.*\n/\*\n  Strict-Transport-Security: max-age=31536000; includeSubDomains\n})
    expect(described_class.render("cloudflare")).to eq(described_class.render("netlify"))
    expect(described_class.render("nginx")).to include('add_header Strict-Transport-Security "max-age=31536000; includeSubDomains" always;')
    expect(described_class.render("caddy")).to include("header {\n  Strict-Transport-Security \"max-age=31536000; includeSubDomains\"")
    expect { described_class.render("apache") }.to raise_error(ArgumentError)
  end

  it "parses options and rejects bad ones" do
    options, error = described_class.parse(%w[-t nginx,caddy -o out --preload --coep credentialless -f])
    expect(error).to be_nil
    expect(options).to include(targets: %w[nginx caddy], output: "out", preload: true, coep: "credentialless", force: true)
    expect(described_class.parse([]).first[:targets]).to eq(described_class::TARGETS.keys)
    expect(described_class.parse(%w[-t all]).first[:targets]).to eq(described_class::TARGETS.keys)
    expect(described_class.parse(%w[-t iis]).last).to include("unknown target")
    expect(described_class.parse(%w[--coep nope]).last).to include("--coep")
    expect(described_class.parse(%w[--wat]).last).to include("unknown option")
  end

  it "writes one folder per target and refuses to overwrite without --force" do
    options, = described_class.parse(%w[-t netlify,nginx])
    written = described_class.write(options)
    expect(written).to eq(%w[headers/netlify/_headers headers/nginx/rawfeed-headers.conf])
    expect(File.read("headers/netlify/_headers")).to include("Cross-Origin-Opener-Policy: same-origin")
    expect { described_class.write(options) }.to raise_error(RuntimeError, /already exists/)
    options[:force] = true
    expect { described_class.write(options) }.not_to raise_error
  end

  it "exits with status 1 and a hint on bad arguments" do
    expect { described_class.run(%w[-t iis]) }.to output(/unknown target/).to_stdout.and raise_error(SystemExit) { |e| expect(e.status).to eq(1) }
  end
end

RSpec.describe Rawfeed::CLI do
  it "routes doctor and headers" do
    expect(Rawfeed::Doctor).to receive(:run).with(["."])
    described_class.run(%w[doctor .])
    expect(Rawfeed::Headers).to receive(:run).with(%w[-t caddy])
    described_class.run(%w[headers -t caddy])
  end
end
