# frozen_string_literal: true

require "spec_helper"
require "tmpdir"
require "fileutils"
require "jekyll"
require "json"

# Builds a small site with the real Jekyll, jekyll-paginate-v2 and jekyll-archives, using stub
# layouts, so the language plugin is tested without the full theme.
RSpec.describe "Rawfeed::I18n generator" do
  def write(path, content)
    full = File.join(@source, path)
    FileUtils.mkdir_p(File.dirname(full))
    File.write(full, content)
  end

  def out(path)
    File.read(File.join(@dest, path))
  end

  def out?(path)
    File.exist?(File.join(@dest, path))
  end

  def build(languages)
    generic = +"title: Test\n"
    generic << "layout:\n  language:\n    available: #{languages.to_json}\n" if languages
    write("_data/generic.yml", generic)
    config = Jekyll.configuration(
      "source" => @source, "destination" => @dest, "quiet" => true, "skip_config_files" => false
    )
    @site = Jekyll::Site.new(config)
    @site.process
  end

  around do |example|
    Dir.mktmpdir("rawfeed-i18n") do |dir|
      @source = File.join(dir, "site")
      @dest = File.join(dir, "out")
      FileUtils.mkdir_p(@source)
      example.run
    end
  end

  before do
    allow(Jekyll.logger).to receive(:warn)
    write("_config.yml", <<~YML)
      title: Test
      plugins: [jekyll-paginate-v2, jekyll-archives]
      permalink: "/blog/:title/"
      include: ["_pages"]
      pagination:
        enabled: true
        collection: posts
        per_page: 1
        permalink: "/page/:num/"
        sort_field: date
        sort_reverse: true
      jekyll-archives:
        enabled: [tags]
        layout: tagpage
        permalinks:
          tag: /blog/tags/:name/
    YML
    write("_layouts/default.html", %(<html lang="{{ page.lang }}"><body>{{ content }}</body></html>))
    write("_layouts/post.html", "---\nlayout: default\n---\nPOST {{ page.title }}|{% for t in page.translations %}{{ t[0] }}={{ t[1] }};{% endfor %}")
    write("_layouts/blog.html", "---\nlayout: default\n---\nBLOG {{ page.lang_code }} {{ paginator.page }}/{{ paginator.total_pages }}{% for p in paginator.posts %} [{{ p.url }}]{% endfor %}")
    write("_layouts/tagpage.html", "---\nlayout: default\n---\nTAG {{ page.title }}{% for p in page.posts %} [{{ p.url }}]{% endfor %}")
    write("index.md", "---\nlayout: default\npermalink: /\n---\nHOME {{ page.lang_code }}\n")
    write("blog/index.md", "---\nlayout: blog\ntitle: blog\npagination:\n  enabled: true\npermalink: /blog/\n---\n")
    write("_posts/2024-01-01-neutral.md", "---\nlayout: post\ntitle: Neutral\ntags: [shared]\n---\nbody\n")
    write("_posts/pt-br/2024-01-02-ola.md", "---\nlayout: post\ntitle: Ola\nref: hello\ntags: [shared, pt]\n---\nola\n")
    write("_posts/en-us/2024-01-02-hello.md", "---\nlayout: post\ntitle: Hello\nref: hello\ntags: [shared, en]\n---\nhello\n")
    write("_pages/about.md", "---\nlayout: default\ntitle: About\npermalink: /about/\n---\nabout\n")
    write("_pages/pt-br/sobre.md", "---\nlayout: default\ntitle: Sobre\npermalink: /about/\n---\nsobre\n")
    write("assets/js/blog.js", "---\n---\nvar lang = \"{{ page.lang_code }}\";\n")
  end

  context "with three languages" do
    before { build(%w[pt-br en-us es-es]) }

    it "puts every language under its code" do
      expect(out?("pt-br/blog/ola/index.html")).to be(true)
      expect(out?("en-us/blog/hello/index.html")).to be(true)
      expect(out?("pt-br/index.html")).to be(true)
      expect(out?("es-es/index.html")).to be(true)
      expect(out("pt-br/index.html")).to include("HOME pt-br")
    end

    it "sets the html lang of each language" do
      expect(out("pt-br/blog/ola/index.html")).to include('<html lang="pt-BR">')
      expect(out("en-us/blog/hello/index.html")).to include('<html lang="en-US">')
    end

    it "shows neutral posts in every language and removes the unprefixed copy" do
      %w[pt-br en-us es-es].each { |code| expect(out?("#{code}/blog/neutral/index.html")).to be(true) }
      expect(out?("blog/neutral/index.html")).to be(false)
      expect(out?("blog/index.html")).to be(false)
    end

    it "keeps translated posts out of the other languages" do
      expect(out?("es-es/blog/ola/index.html")).to be(false)
      expect(out?("pt-br/blog/hello/index.html")).to be(false)
    end

    it "links translations through ref" do
      expect(out("pt-br/blog/ola/index.html")).to include("en-us=/en-us/blog/hello/;")
      expect(out("en-us/blog/hello/index.html")).to include("pt-br=/pt-br/blog/ola/;")
    end

    it "links the copies of a neutral post to each other" do
      expect(out("pt-br/blog/neutral/index.html")).to include("en-us=/en-us/blog/neutral/;")
      expect(out("pt-br/blog/neutral/index.html")).to include("es-es=/es-es/blog/neutral/;")
    end

    it "paginates the blog of each language with its own posts" do
      page1 = out("pt-br/blog/index.html")
      page2 = out("pt-br/blog/page/2/index.html")
      expect(page1).to include("BLOG pt-br 1/2")
      expect([page1, page2].join).to include("[/pt-br/blog/ola/]", "[/pt-br/blog/neutral/]")
      expect(out("es-es/blog/index.html")).to include("BLOG es-es 1/1").and include("[/es-es/blog/neutral/]")
      expect(out("es-es/blog/index.html")).not_to include("ola")
    end

    it "builds the tag pages per language" do
      expect(out("en-us/blog/tags/shared/index.html")).to include("[/en-us/blog/hello/]", "[/en-us/blog/neutral/]")
      expect(out("en-us/blog/tags/shared/index.html")).not_to include("ola")
      expect(out?("en-us/blog/tags/pt/index.html")).to be(false)
      expect(out?("pt-br/blog/tags/pt/index.html")).to be(true)
      expect(out?("blog/tags/shared/index.html")).to be(false)
    end

    it "uses the translated page instead of the neutral copy at the same URL" do
      expect(out("pt-br/about/index.html")).to include("sobre")
      expect(out("en-us/about/index.html")).to include("about")
    end

    it "gives each language its own copy of the Liquid-rendered scripts" do
      expect(out("assets/js/pt-br/blog.js")).to include('var lang = "pt-br";')
      expect(out?("assets/js/blog.js")).to be(false)
    end

    it "sends the site root to the default language" do
      root = out("index.html")
      expect(root).to include('http-equiv="refresh" content="0; url=/pt-br/"')
      expect(root).to include('hreflang="x-default" href="/pt-br/"')
      expect(root).to include('<a href="/es-es/" lang="es-ES">')
    end

    it "exposes the language data to the templates" do
      data = @site.config["rawfeed_i18n"]
      expect(data["default"]).to eq("pt-br")
      expect(data["langs"].map { |l| l["code"] }).to eq(%w[pt-br en-us es-es])
      expect(data["paths"]["en-us"]["blog"]).to eq("/en-us/blog/")
    end

    it "warns about post files without a date in a language folder" do
      write("_posts/pt-br/semdata.md", "---\ntitle: Sem data\n---\nx\n")
      build(%w[pt-br en-us es-es])
      expect(Jekyll.logger).to have_received(:warn).with("i18n:", /semdata\.md was skipped/)
    end

    it "builds without duplicate output files for the same URL" do
      urls = @site.posts.docs.map(&:url) + @site.pages.map(&:url)
      expect(urls.compact.tally.select { |_, count| count > 1 }).to eq({})
    end
  end

  context "with one language or none" do
    it "does nothing with a single language" do
      build(["pt-br"])
      expect(@site.config).not_to have_key("rawfeed_i18n")
      expect(out?("blog/neutral/index.html")).to be(true)
      expect(out?("pt-br/blog/neutral/index.html")).to be(false)
      expect(out("index.html")).to include("HOME")
    end

    it "does nothing when no language is configured" do
      build(nil)
      expect(@site.config).not_to have_key("rawfeed_i18n")
      expect(out?("blog/tags/shared/index.html")).to be(true)
      expect(out?("blog/ola/index.html")).to be(true)
    end
  end
end
