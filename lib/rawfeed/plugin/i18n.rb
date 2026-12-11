# frozen_string_literal: true

# Dynamic multi-language support.
#
#   layout:
#     language:
#       default: "en-US"                  # language of the files at the root; no URL prefix
#       available: ["pt-br", "es-es"]     # the other languages, served under /<code>/
#
# With only the default language nothing is changed in the site. See
# docs/user-guide/15-languages.md for the folder layout and the front matter keys.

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

    # The languages of the site, the default one first (see Rawfeed::I18n.site_languages).
    def self.languages(site)
      site_languages(site.data["generic"]) do |value|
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
        @default = @langs.first
        @datelang_keys = I18n.datelang_keys
        site.config["rawfeed_lang"] = @default.to_h(@datelang_keys)
        warn_deprecated_keys
        return if @langs.size < 2

        @by_code = @langs.to_h { |lang| [lang.code, lang] }
        @groups = Hash.new { |hash, key| hash[key] = {} }
        @paths = Hash.new { |hash, key| hash[key] = {} }

        warn_about_language_folders
        process_collections
        process_pages
        tags = build_tag_pages
        group_pages_by_address
        link_translations
        store_config(tags)
      end

      private

      # ---- helpers -------------------------------------------------------------------------

      def default?(lang)
        lang.code == @default.code
      end

      # The default language has no prefix.
      def prefix(lang, url)
        url = "/#{url}" unless url.start_with?("/")
        return url if default?(lang) || url == "/#{lang.code}" || url.start_with?("/#{lang.code}/")

        "/#{lang.code}#{url}"
      end

      def warn_deprecated_keys
        generic = @site.data["generic"]
        return unless generic.is_a?(Hash)

        if generic.key?("datelang")
          Jekyll.logger.warn("i18n:", "datelang in _data/generic.yml is no longer used: dates follow the language. Remove it.")
        end
        return unless I18n.dig_hash(generic, "default", "lang")

        Jekyll.logger.warn("i18n:", "default.lang is deprecated: use layout.language.default in _data/generic.yml.")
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

      def warn_about_language_folders
        %w[_posts _drafts _pixels _pages].each do |root|
          Dir.glob(File.join(@site.source, root, "*")).sort.each do |dir|
            next unless File.directory?(dir)

            name = File.basename(dir)
            code = Language.normalize(name)
            if code && @by_code.key?(code)
              warn_dateless(dir, root, name)
            elsif name.match?(LANGUAGE_LIKE)
              Jekyll.logger.warn("i18n:", "#{root}/#{name} is not in layout.language.available; its content is treated as #{@default.code}")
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

      # ---- posts and pixels ----------------------------------------------------------------

      # A document belongs to the language of its folder; at the root it is the default language.
      def process_collections
        %w[posts pixels].each do |label|
          collection = @site.collections[label]
          next unless collection

          collection.docs.each do |doc|
            lang = folder_lang(doc.relative_path, ["_#{label}", "_drafts"]) || @default
            localize_doc(doc, lang)
            register_ref(doc, lang)
          end
        end
        @site.instance_variable_set(:@post_attr_hash, {})
      end

      def localize_doc(doc, lang)
        base_url = doc.url
        apply_lang(doc.data, lang)
        return if default?(lang)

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
        clones = [] # [lang, clone, source relative path]
        taken = {}  # URLs of the translated pages

        @site.pages.dup.each do |page|
          next unless page.instance_of?(Jekyll::Page)

          rel = page.relative_path.to_s.sub(%r{\A/}, "")
          if (lang = folder_lang(rel, %w[_pages]))
            localize_page(page, lang)
            register_ref(page, lang)
            taken[page.url] = true
          elsif rel.start_with?("_pages/")
            apply_lang(page.data, @default)
            register_ref(page, @default)
          elsif LOCALIZED_ASSETS.include?(rel)
            apply_lang(page.data, @default)
            others.each { |l| clones << [l, clone_page(page, l, asset_url(rel, l)), rel] }
          elsif structural_page?(page, rel)
            keep_as_default(page, rel)
            others.each { |l| clones << [l, clone_page(page, l, prefix(l, page.url)), rel] }
          end
        end

        clones.each do |lang, clone, rel|
          record_system_path(rel, lang, clone.url)
          @site.pages << clone unless taken[clone.url] # a translation replaces the copy
        end
      end

      def others
        @langs.drop(1)
      end

      # Home, blog, tags and pixels exist in every language, as does a page with `i18n: true`.
      def structural_page?(page, rel)
        SYSTEM_PAGES.value?(rel) || page.data["i18n"] == true
      end

      def keep_as_default(page, rel)
        apply_lang(page.data, @default)
        register_ref(page, @default)
        filter_pagination(page, @default)
        record_system_path(rel, @default, page.url)
      end

      def filter_pagination(page, lang)
        return unless page.data["pagination"].is_a?(Hash)

        page.data["pagination"] = page.data["pagination"].merge("locale" => lang.code)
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
        filter_pagination(page, lang) # a translated blog page lists only the posts of its language
        return if default?(lang)

        page.data["permalink"] = prefix(lang, page_url(page))
        reset_memo(page)
      end

      def clone_page(orig, lang, url)
        dir = File.dirname(orig.relative_path.to_s)
        dir = "" if dir == "."
        base = orig.instance_variable_get(:@base) || @site.source
        page = Jekyll::Page.new(@site, base, dir, orig.name)
        apply_lang(page.data, lang)
        page.data["permalink"] = url
        filter_pagination(page, lang)
        page
      end

      def record_system_path(rel, lang, url)
        key = SYSTEM_PAGES.key(rel)
        @paths[lang.code][key] = url if key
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

      # Pages with the same address apart from the language prefix are translations of each other.
      def group_pages_by_address
        @site.pages.each do |page|
          lang = @by_code[page.data["lang_code"]]
          next unless lang && !page.url.start_with?("/assets/")

          address = default?(lang) ? page.url : page.url.delete_prefix("/#{lang.code}")
          group("url:#{address}", lang, page)
        end
      end

      # Each page and post gets `translations`: { "pt-br" => "/pt-br/blog/ola/" } for the other
      # languages, from its address (pages) or its `ref` key.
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
          result[lang.code] = default?(lang) ? base : merge_files(base, overrides)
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

      # _data/screen/<lang>/generic.yml overrides title, author and default.* per language.
      def merged_generic
        generic = @site.data["generic"] || {}
        screen = @site.data["screen"] || {}
        @langs.each_with_object({}) do |lang, result|
          overrides = screen.find { |key, value| Language.normalize(key) == lang.code && value.is_a?(Hash) }&.last
          own = overrides && overrides["generic"]
          result[lang.code] = own.is_a?(Hash) && !default?(lang) ? Jekyll::Utils.deep_merge_hashes(generic, own) : generic
        end
      end
    end
  end
end
