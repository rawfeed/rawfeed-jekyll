# frozen_string_literal: true

# Dynamic multi-language support.
#
# Enabled by two or more languages in _data/generic.yml:
#
#   layout:
#     language:
#       available: ["pt-br", "en-us", "es-es"]
#
# With 0 or 1 language nothing here runs and the site is built as before. See
# docs/user-guide/15-languages.md for the folder layout and the front matter keys.

require "cgi"
require "set"
require "jekyll"
require_relative "../core/language"

module Rawfeed
  module I18n
    # Pages that are cloned once per language (relative to the site source).
    SYSTEM_PAGES = {
      "home" => "index.md",
      "blog" => "blog/index.md",
      "tags" => "blog/tags/index.md",
      "pixels" => "pixels/index.md"
    }.freeze

    # JavaScript and JSON files rendered with Liquid, so each language gets its own copy.
    LOCALIZED_ASSETS = %w[
      assets/js/blog.js
      assets/js/contact.js
      assets/js/home.js
      assets/js/donate.js
      assets/js/discus.js
      assets/js/toc.js
      assets/json/blog_search.json
    ].freeze

    # Reads layout.language.available from _data/generic.yml (see Rawfeed::I18n.parse_languages).
    def self.languages(site)
      raw = site.data.dig("generic", "layout", "language", "available")
      parse_languages(raw) do |value|
        Jekyll.logger.warn("i18n:", "ignoring invalid language #{value.inspect} in layout.language.available")
      end
    end

    def self.enabled?(site)
      languages(site).size >= 2
    end

    def self.datelang_keys
      Rawfeed::Datelang::Main.translations.keys
    rescue StandardError
      []
    end

    # Builds the language versions of the site. It runs after jekyll-archives (normal priority)
    # and before jekyll-paginate-v2, jekyll-feed and jekyll-sitemap (lowest priority).
    class Generator < Jekyll::Generator
      safe true
      priority :low

      def generate(site)
        site.config.delete("rawfeed_i18n")
        @site = site
        @langs = I18n.languages(site)
        return if @langs.size < 2

        @by_code = @langs.to_h { |lang| [lang.code, lang] }
        @default = @langs.first
        @datelang_keys = I18n.datelang_keys
        @groups = Hash.new { |hash, key| hash[key] = {} }
        @paths = Hash.new { |hash, key| hash[key] = {} }

        warn_about_post_folders
        process_posts
        process_pages
        add_root_redirect
        tags = build_tag_pages
        link_translations
        store_config(tags)
      end

      private

      # ---- helpers -------------------------------------------------------------------------

      def prefix(lang, url)
        url = "/#{url}" unless url.start_with?("/")
        return url if url == "/#{lang.code}" || url.start_with?("/#{lang.code}/")

        "/#{lang.code}#{url}"
      end

      # Jekyll memoizes the URL on the first call, so drop it after changing the permalink.
      def reset_memo(object)
        %i[@url @id].each do |ivar|
          object.instance_variable_set(ivar, nil) if object.instance_variable_defined?(ivar)
        end
      end

      def apply_lang(data, lang)
        data["lang"] = lang.bcp47
        data["lang_code"] = lang.code
        data["lang_og"] = lang.og
        data["datelang_key"] = lang.datelang_key(@datelang_keys)
        data["locale"] = lang.code
      end

      # "_posts/pt-br/x.md" -> the pt-br Language when "pt-br" is in the list.
      def folder_lang(relative_path, roots)
        parts = relative_path.to_s.split("/")
        return nil unless parts.length >= 3 && roots.include?(parts[0])

        @by_code[Language.normalize(parts[1])]
      end

      def group(key, lang, object)
        @groups[key][lang.code] = object
      end

      def warn_about_post_folders
        %w[_posts _drafts].each do |root|
          Dir.glob(File.join(@site.source, root, "*")).sort.each do |dir|
            next unless File.directory?(dir)

            name = File.basename(dir)
            code = Language.normalize(name)
            if code && @by_code.key?(code)
              warn_dateless(dir, root, name)
            elsif name.match?(LANGUAGE_LIKE)
              Jekyll.logger.warn("i18n:", "#{root}/#{name} is not in layout.language.available; its content is treated as language-neutral")
            end
          end
        end
      end

      # Jekyll skips posts without a YYYY-MM-DD- prefix and says nothing.
      def warn_dateless(dir, root, name)
        return unless root == "_posts"

        Dir.glob(File.join(dir, "**", "*.{md,markdown,html}")).sort.each do |file|
          base = File.basename(file)
          next if base.start_with?("_", ".") || base.match?(Jekyll::Document::DATE_FILENAME_MATCHER)

          Jekyll.logger.warn("i18n:", "_posts/#{name}/#{base} was skipped by Jekyll: post file names must start with YYYY-MM-DD-")
        end
      end

      # ---- posts ---------------------------------------------------------------------------

      def process_posts
        docs = @site.posts.docs
        neutral = []

        docs.each do |doc|
          lang = folder_lang(doc.relative_path, %w[_posts _drafts])
          if lang
            localize_doc(doc, lang)
            register_ref(doc, lang)
          else
            neutral << doc
          end
        end

        neutral_ids = neutral.map(&:object_id).to_set
        translated = Hash.new { |hash, key| hash[key] = {} }
        docs.each do |doc|
          code = doc.data["lang_code"]
          translated[code][doc.url] = doc if code && !neutral_ids.include?(doc.object_id)
        end

        clones = []
        neutral.each do |doc|
          @langs.each do |lang|
            clone = Jekyll::Document.new(doc.path, site: @site, collection: doc.collection)
            clone.read
            localize_doc(clone, lang, neutral: true)
            key = "neutral:#{doc.relative_path}"
            if (winner = translated[lang.code][clone.url])
              group(key, lang, winner) # a translation with the same URL replaces the neutral copy
            else
              group(key, lang, clone)
              clones << clone
            end
          end
        end

        docs.reject! { |doc| neutral_ids.include?(doc.object_id) }
        docs.concat(clones)
        docs.sort!
        @site.instance_variable_set(:@post_attr_hash, {})
      end

      def localize_doc(doc, lang, neutral: false)
        base_url = doc.url
        apply_lang(doc.data, lang)
        doc.data["neutral"] = true if neutral
        doc.data["permalink"] = prefix(lang, base_url)
        reset_memo(doc)
      end

      def register_ref(object, lang)
        ref = object.data["ref"].to_s.strip
        return if ref.empty?

        slot = @groups["ref:#{ref}"]
        if slot.key?(lang.code)
          Jekyll.logger.warn("i18n:", "ref #{ref.inspect} is used twice in #{lang.code}; the translation link points to the last one")
        end
        slot[lang.code] = object
      end

      # ---- pages ---------------------------------------------------------------------------

      def process_pages
        replaced = Set.new
        added = []
        neutral_clones = [] # [group key, lang, clone]
        translated = Hash.new { |hash, key| hash[key] = {} }

        @site.pages.dup.each do |page|
          next unless page.instance_of?(Jekyll::Page)

          rel = page.relative_path.to_s.sub(%r{\A/}, "")
          if (lang = folder_lang(rel, %w[_pages]))
            localize_page(page, lang)
            register_ref(page, lang)
            translated[lang.code][page.url] = page
          elsif LOCALIZED_ASSETS.include?(rel)
            replaced << page.object_id
            @langs.each { |l| added << clone_page(page, l, asset_url(rel, l)) }
          elsif neutral_page?(page, rel)
            replaced << page.object_id
            @langs.each { |l| neutral_clones << ["neutral:#{rel}", l, clone_page(page, l), rel] }
          end
        end

        neutral_clones.each do |key, lang, clone, rel|
          if (winner = translated[lang.code][clone.url])
            group(key, lang, winner) # a translation with the same URL replaces the neutral copy
          else
            group(key, lang, clone)
            added << clone
          end
          record_system_path(rel, lang, clone)
        end

        @site.pages.reject! { |page| replaced.include?(page.object_id) }
        @site.pages.concat(added)
      end

      def neutral_page?(page, rel)
        SYSTEM_PAGES.value?(rel) || rel.start_with?("_pages/") || page.data["i18n"] == true
      end

      def page_url(page)
        permalink = page.data["permalink"].to_s
        permalink.empty? ? "/#{page.basename}/" : permalink
      end

      def asset_url(rel, lang)
        File.join("/", File.dirname(rel), lang.code, File.basename(rel))
      end

      def localize_page(page, lang)
        apply_lang(page.data, lang)
        page.data["permalink"] = prefix(lang, page_url(page))
        reset_memo(page)
      end

      def clone_page(orig, lang, url = nil)
        dir = File.dirname(orig.relative_path.to_s)
        dir = "" if dir == "."
        base = orig.instance_variable_get(:@base) || @site.source
        page = Jekyll::Page.new(@site, base, dir, orig.name)
        apply_lang(page.data, lang)
        page.data["neutral"] = true
        page.data["permalink"] = url || prefix(lang, page_url(orig))
        if page.data["pagination"].is_a?(Hash)
          page.data["pagination"] = page.data["pagination"].merge("locale" => lang.code)
        end
        page
      end

      def record_system_path(rel, lang, page)
        key = SYSTEM_PAGES.key(rel)
        @paths[lang.code][key] = page.data["permalink"] if key
      end

      # "/" has no language: a small page sends the visitor to a language (see i18n.js).
      def add_root_redirect
        target = "#{@site.baseurl}/#{@default.code}/"
        links = @langs.map do |lang|
          href = CGI.escapeHTML("#{@site.baseurl}/#{lang.code}/")
          %(<link rel="alternate" hreflang="#{CGI.escapeHTML(lang.bcp47)}" href="#{href}">)
        end
        items = @langs.map do |lang|
          href = CGI.escapeHTML("#{@site.baseurl}/#{lang.code}/")
          %(<li><a href="#{href}" lang="#{CGI.escapeHTML(lang.bcp47)}">#{CGI.escapeHTML(lang.label)}</a></li>)
        end
        codes = CGI.escapeHTML(@langs.map(&:code).join(","))

        page = Jekyll::PageWithoutAFile.new(@site, @site.source, "", "index.html")
        page.content = <<~HTML
          <!doctype html>
          <html lang="#{CGI.escapeHTML(@default.bcp47)}">
          <head>
          <meta charset="utf-8">
          <meta name="viewport" content="width=device-width, initial-scale=1">
          <meta name="robots" content="noindex">
          <meta http-equiv="refresh" content="0; url=#{CGI.escapeHTML(target)}">
          <link rel="canonical" href="#{CGI.escapeHTML(target)}">
          <link rel="alternate" hreflang="x-default" href="#{CGI.escapeHTML(target)}">
          #{links.join("\n")}
          <title>#{CGI.escapeHTML(@default.label)}</title>
          <script src="#{CGI.escapeHTML(@site.baseurl.to_s)}/assets/js/i18n.js" data-langs="#{codes}" data-default="#{CGI.escapeHTML(@default.code)}" data-base="#{CGI.escapeHTML(@site.baseurl.to_s)}" defer></script>
          </head>
          <body>
          <ul>
          #{items.join("\n")}
          </ul>
          </body>
          </html>
        HTML
        page.data["permalink"] = "/"
        page.data["sitemap"] = false
        @site.pages << page
      end

      # ---- tags ----------------------------------------------------------------------------

      # jekyll-archives builds one tag page per tag name from all posts, mixing languages.
      # Replace those pages with one set per language.
      def build_tag_pages
        config = @site.config["jekyll-archives"]
        return {} unless config.is_a?(Hash)

        enabled = Array(config["enabled"]).map(&:to_s)
        return {} unless enabled.include?("tags") || enabled.include?("all")

        @site.pages.reject! do |page|
          defined?(Jekyll::Archives::Archive) && page.is_a?(Jekyll::Archives::Archive) && page.type == "tag"
        end

        template = config.dig("permalinks", "tag") || "/tag/:name/"
        layout = config.dig("layouts", "tag") || config["layout"] || "archive"

        @langs.each_with_object({}) do |lang, result|
          by_name = Hash.new { |hash, key| hash[key] = [] }
          @site.posts.docs.each do |doc|
            next unless doc.data["lang_code"] == lang.code

            Array(doc.data["tags"]).each { |tag| by_name[tag.to_s] << doc }
          end

          pairs = by_name.sort_by { |name, _| name.downcase }.map do |name, posts|
            [name, posts.sort_by(&:date).reverse]
          end
          pairs.each do |name, posts|
            @site.pages << tag_page(lang, name, posts, template, layout, config["slug_mode"])
          end
          result[lang.code] = pairs
        end
      end

      def tag_page(lang, name, posts, template, layout, slug_mode)
        slug = Jekyll::Utils.slugify(name, mode: slug_mode)
        page = Jekyll::PageWithoutAFile.new(@site, @site.source, "", "index.html")
        page.content = ""
        page.data["layout"] = layout
        page.data["type"] = "tag"
        page.data["title"] = name
        page.data["posts"] = posts
        page.data["permalink"] = prefix(lang, template.sub(":name", slug))
        apply_lang(page.data, lang)
        page
      end

      # ---- translations and data -----------------------------------------------------------

      # Each page and post gets `translations`: { "en-us" => "/en-us/blog/welcome/" } for the other
      # languages, from its `ref` key (or from the clone it shares an origin with).
      def link_translations
        @groups.each_value do |members|
          members.each do |code, object|
            others = members.reject { |other_code, _| other_code == code }
            object.data["translations"] = (object.data["translations"] || {}).merge(others.transform_values(&:url))
          end
        end
      end

      def store_config(tags)
        @site.config["rawfeed_i18n"] = {
          "enabled" => true,
          "default" => @default.code,
          "langs" => @langs.map { |lang| lang.to_h(@datelang_keys) },
          "paths" => @paths,
          "tags" => tags,
          "screen" => merged_screen,
          "generic" => merged_generic
        }
      end

      def language_key?(key)
        @by_code.key?(Language.normalize(key))
      end

      # _data/screen/<lang>/<file>.yml over _data/screen/<file>.yml. Hashes are merged key by key,
      # lists and scalars are replaced.
      def merged_screen
        screen = @site.data["screen"]
        return {} unless screen.is_a?(Hash)

        base = screen.reject { |key, _| language_key?(key) }
        @langs.each_with_object({}) do |lang, result|
          overrides = screen.find { |key, value| Language.normalize(key) == lang.code && value.is_a?(Hash) }&.last || {}
          result[lang.code] = merge_files(base, overrides)
        end
      end

      def merge_files(base, overrides)
        merged = base.dup
        overrides.each do |name, value|
          merged[name] = if merged[name].is_a?(Hash) && value.is_a?(Hash)
                           Jekyll::Utils.deep_merge_hashes(merged[name], value)
                         else
                           value
                         end
        end
        merged
      end

      # _data/screen/<lang>/generic.yml overrides title, author, datelang and default.* per language.
      def merged_generic
        generic = @site.data["generic"] || {}
        screen = @site.data["screen"] || {}
        @langs.each_with_object({}) do |lang, result|
          overrides = screen.find { |key, value| Language.normalize(key) == lang.code && value.is_a?(Hash) }&.last
          own = overrides && overrides["generic"]
          datelang = generic["datelang"].is_a?(Hash) ? generic["datelang"].dup : {}
          datelang["lang"] = lang.datelang_key(@datelang_keys)
          merged = generic.merge("datelang" => datelang)
          result[lang.code] = own.is_a?(Hash) ? Jekyll::Utils.deep_merge_hashes(merged, own) : merged
        end
      end
    end
  end
end
