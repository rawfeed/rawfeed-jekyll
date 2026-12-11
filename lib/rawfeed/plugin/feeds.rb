# frozen_string_literal: true

require "jekyll"

module Rawfeed
  # Extra feeds, all off by default (see `feeds` in _data/generic.yml). The site-wide Atom feed is still
  # made by jekyll-feed. This generator adds, when asked:
  #
  #   /feed.json                          JSON Feed of the whole site (feeds.json)
  #   /feed/tags/<tag>.xml  and .json     one feed per tag (feeds.tags)
  #   /feed/<lang>.xml      and .json     one feed per language (feeds.languages, sites with 2+ languages)
  #   /feed/<lang>/tags/<tag>.xml / .json one feed per tag and language
  #
  # The pages are Liquid templates (_includes/feed/atom.xml and json.json), rendered with the other
  # pages, so the content of each post is already converted to HTML.
  class Feeds < Jekyll::Generator
    safe true
    priority :lowest

    DEFAULTS = { "json" => false, "tags" => false, "languages" => false, "full_content" => false, "limit" => 20 }.freeze

    # The settings of `feeds` with the defaults filled in.
    def self.settings(site)
      configured = site.data.dig("generic", "feeds")
      DEFAULTS.merge(configured.is_a?(Hash) ? configured : {})
    end

    # The feeds to make, as [path, format, language code or nil, tag or nil].
    def self.plan(settings, languages, tags_by_language)
      formats = settings["json"] == true ? %w[xml json] : %w[xml]
      plan = []
      plan << ["feed.json", "json", nil, nil] if settings["json"] == true
      scopes = settings["languages"] == true && languages.size >= 2 ? languages : [nil]
      scopes.each do |lang|
        prefix = lang ? "feed/#{lang}" : "feed"
        formats.each { |format| plan << ["#{prefix}.#{format}", format, lang, nil] } if lang
        next unless settings["tags"] == true

        (tags_by_language[lang] || []).each do |tag|
          formats.each { |format| plan << ["#{prefix}/tags/#{Jekyll::Utils.slugify(tag)}.#{format}", format, lang, tag] }
        end
      end
      plan
    end

    def generate(site)
      settings = self.class.settings(site)
      return unless settings["json"] == true || settings["tags"] == true || settings["languages"] == true

      i18n = site.config["rawfeed_i18n"]
      languages = i18n ? Array(i18n["langs"]).map { |l| l["code"] } : []
      tags_by_language = {}
      ([nil] + languages).each do |lang|
        posts = lang ? site.posts.docs.select { |p| p.data["lang_code"] == lang } : site.posts.docs
        tags_by_language[lang] = posts.flat_map { |p| Array(p.data["tags"]) }.uniq.sort
      end

      self.class.plan(settings, languages, tags_by_language).each do |path, format, lang, tag|
        site.pages << feed_page(site, path, format, lang, tag, settings)
      end
    end

    private

    def feed_page(site, path, format, lang, tag, settings)
      page = Jekyll::PageWithoutAFile.new(site, site.source, File.dirname(path) == "." ? "" : File.dirname(path), File.basename(path))
      page.content = "{% include feed/#{format == 'json' ? 'json.json' : 'atom.xml'} %}"
      page.data.merge!(
        "layout" => nil, "sitemap" => false, "feed_lang" => lang, "feed_tag" => tag,
        "feed_full" => settings["full_content"] == true, "feed_limit" => settings["limit"].to_i.clamp(1, 1000)
      )
      page.data["lang_code"] = lang if lang
      page
    end
  end
end
