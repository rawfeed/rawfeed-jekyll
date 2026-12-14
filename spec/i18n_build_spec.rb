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

  def build(languages, default: "en-US")
    generic = +"title: Test\n"
    generic << "layout:\n  language:\n    default: #{default.to_json}\n"
    generic << "    available: #{languages.to_json}\n" if languages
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
    write("_posts/2024-01-01-root.md", "---\nlayout: post\ntitle: Root\ntags: [shared]\n---\nbody\n")
    write("_posts/2024-01-02-hello.md", "---\nlayout: post\ntitle: Hello\nref: hello\ntags: [shared, en]\n---\nhello\n")
    write("_posts/pt-br/2024-01-02-ola.md", "---\nlayout: post\ntitle: Ola\nref: hello\ntags: [shared, pt]\n---\nola\n")
    write("_pages/about.md", "---\nlayout: default\ntitle: About\npermalink: /about/\n---\nabout\n")
    write("_pages/only-english.md", "---\nlayout: default\ntitle: Only\npermalink: /only/\n---\nonly\n")
    write("_pages/pt-br/about.md", "---\nlayout: default\ntitle: Sobre\npermalink: /about/\n---\nsobre\n")
    write("_pages/date.md", "---\nlayout: default\npermalink: /date/\n---\n{% datelang date:\"2024-03-05\" %}\n")
    write("_pages/pt-br/date.md", "---\nlayout: default\npermalink: /date/\n---\n{% datelang date:\"2024-03-05\" %}\n")
    write("assets/js/search.js", "---\n---\nvar lang = \"{{ page.lang_code }}\";\n")
  end

  context "with English at the root, Portuguese and Spanish" do
    before { build(%w[en-us pt-br es-es]) }

    it "keeps the default language without a prefix" do
      expect(out?("blog/hello/index.html")).to be(true)
      expect(out?("blog/root/index.html")).to be(true)
      expect(out?("about/index.html")).to be(true)
      expect(out("index.html")).to include("HOME en-us").and include('<html lang="en-US">')
      expect(out?("en-us/index.html")).to be(false)
    end

    it "puts the other languages under their code" do
      expect(out?("pt-br/blog/ola/index.html")).to be(true)
      expect(out("pt-br/index.html")).to include("HOME pt-br").and include('<html lang="pt-BR">')
      expect(out?("es-es/index.html")).to be(true)
    end

    it "shows in each language only its own posts and pages" do
      expect(out?("pt-br/blog/root/index.html")).to be(false)
      expect(out?("pt-br/blog/hello/index.html")).to be(false)
      expect(out?("pt-br/only/index.html")).to be(false)
      expect(out("pt-br/about/index.html")).to include("sobre")
      expect(out("about/index.html")).to include("about")
    end

    it "links posts through ref and pages through their address" do
      expect(out("blog/hello/index.html")).to include("pt-br=/pt-br/blog/ola/;")
      expect(out("pt-br/blog/ola/index.html")).to include("en-us=/blog/hello/;")
      page = @site.pages.find { |p| p.url == "/about/" }
      expect(page.data["translations"]).to eq("pt-br" => "/pt-br/about/")
    end

    it "paginates a translated blog page with the posts of its language only" do
      write("_pages/pt-br/blog/index.md", "---\nlayout: blog\ntitle: Blog PT\npagination:\n  enabled: true\npermalink: /blog/\n---\n")
      build(%w[en-us pt-br es-es])
      text = out("pt-br/blog/index.html")
      expect(text).to include("BLOG pt-br", "[/pt-br/blog/ola/]")
      expect(text).not_to include("/blog/hello/", "/blog/root/")
    end

    it "paginates the blog of each language with its own posts" do
      pages = [out("blog/index.html"), out("blog/page/2/index.html")]
      expect(pages.first).to include("BLOG en-us 1/2")
      expect(pages.join).to include("[/blog/hello/]", "[/blog/root/]")
      expect(pages.join).not_to include("ola")
      expect(out("pt-br/blog/index.html")).to include("BLOG pt-br 1/1").and include("[/pt-br/blog/ola/]")
    end

    it "still builds the blog of a language without posts" do
      expect(out("es-es/blog/index.html")).to include("BLOG es-es")
      expect(out("es-es/blog/index.html")).not_to include("[/")
    end

    it "builds the tag pages per language" do
      expect(out("blog/tags/shared/index.html")).to include("[/blog/hello/]", "[/blog/root/]")
      expect(out("blog/tags/shared/index.html")).not_to include("ola")
      expect(out("pt-br/blog/tags/shared/index.html")).to include("[/pt-br/blog/ola/]")
      expect(out?("blog/tags/pt/index.html")).to be(false)
    end

    it "formats dates in the language of the page" do
      expect(out("date/index.html")).to include("Mar 05, 2024")
      expect(out("pt-br/date/index.html")).to include("05 Mar 2024")
    end

    it "copies the Liquid-rendered scripts only for the other languages" do
      expect(out("assets/js/search.js")).to include('var lang = "en-us";')
      expect(out("assets/js/pt-br/search.js")).to include('var lang = "pt-br";')
    end

    it "exposes the language data to the templates" do
      data = @site.config["rawfeed_i18n"]
      expect(data["default"]).to eq("en-us")
      expect(data["langs"].map { |l| l["code"] }).to eq(%w[en-us pt-br es-es])
      expect(data["paths"]["en-us"]["blog"]).to eq("/blog/")
      expect(data["paths"]["pt-br"]["blog"]).to eq("/pt-br/blog/")
    end

    it "warns about post files without a date in a language folder" do
      write("_posts/pt-br/semdata.md", "---\ntitle: Sem data\n---\nx\n")
      build(%w[pt-br es-es])
      expect(Jekyll.logger).to have_received(:warn).with("i18n:", /semdata\.md was skipped/)
    end

    it "builds without duplicate output files for the same URL" do
      urls = @site.posts.docs.map(&:url) + @site.pages.map(&:url)
      expect(urls.compact.tally.select { |_, count| count > 1 }).to eq({})
    end
  end

  context "with only the default language" do
    it "changes nothing in the addresses" do
      build(nil)
      expect(@site.config).not_to have_key("rawfeed_i18n")
      expect(@site.config["rawfeed_lang"]["bcp47"]).to eq("en-US")
      expect(out?("blog/root/index.html")).to be(true)
      expect(out?("blog/tags/shared/index.html")).to be(true)
      expect(out("date/index.html")).to include("Mar 05, 2024")
    end

    it "formats dates in the default language" do
      FileUtils.rm_rf(File.join(@source, "_pages/pt-br"))
      build(["pt-br"], default: "pt-br")
      expect(@site.config).not_to have_key("rawfeed_i18n")
      expect(out("date/index.html")).to include("05 Mar 2024")
    end

    it "warns about the old keys" do
      build(nil)
      write("_data/generic.yml", "datelang:\n  lang: pt_PT\ndefault:\n  lang: en-US\n")
      Jekyll::Site.new(@site.config).process
      expect(Jekyll.logger).to have_received(:warn).with("i18n:", /datelang/)
      expect(Jekyll.logger).to have_received(:warn).with("i18n:", /default\.lang is deprecated/)
    end
  end
end
