# frozen_string_literal: true

require "set"

module Rawfeed
  # Language codes used by the multi-language support. This file has no dependency on Jekyll, so
  # the CLI and the Jekyll plugin (lib/rawfeed/plugin/i18n.rb) share the same rules.
  module I18n
    # Default selector labels. Override with { code: "pt-br", name: "..." } in the config.
    NATIVE_NAMES = {
      "pt-br" => "Português (Brasil)", "pt-pt" => "Português (Portugal)", "pt" => "Português",
      "en-us" => "English (US)", "en-gb" => "English (UK)", "en" => "English",
      "es-es" => "Español (España)", "es-mx" => "Español (México)", "es" => "Español",
      "fr-fr" => "Français", "fr" => "Français", "de-de" => "Deutsch", "de" => "Deutsch",
      "it-it" => "Italiano", "it" => "Italiano", "ru-ru" => "Русский", "ru" => "Русский",
      "ja-jp" => "日本語", "ja" => "日本語", "zh-cn" => "简体中文", "zh-tw" => "繁體中文", "zh" => "中文"
    }.freeze

    # Language of the files at the root of the site when layout.language.default is missing.
    FALLBACK_DEFAULT = "en-us"
    # Languages whose datelang.json key does not start with the language code.
    DATELANG_ALIASES = { "ja" => "jp", "zh" => "ch" }.freeze

    # Pages of the theme sections, at the root of the site. Each language gets its own copy; a page with
    # the same path in _pages/<code>/ (for example _pages/pt-br/blog/index.md) is its translation.
    SECTION_PAGES = %w[blog/index.md blog/tags/index.md pixels/index.md].freeze

    CODE_FORMAT = /\A[a-z]{2,3}(?:-[a-z0-9]{2,8})*\z/.freeze
    # Folders such as _posts/fr or _posts/fr-fr look like a language; used only to warn.
    LANGUAGE_LIKE = /\A[a-z]{2}(?:-[a-z]{2})?\z/.freeze

    # One language. `code` is the lowercase form used in URLs and folder names.
    class Language
      attr_reader :code, :name

      # "pt_BR", "PT-br" and "pt-br" all become "pt-br". Returns nil for invalid values.
      def self.normalize(value)
        text = value.to_s.strip.downcase.tr("_", "-")
        text.match?(CODE_FORMAT) ? text : nil
      end

      def initialize(code, name = nil)
        @code = code
        @name = name.to_s.strip.empty? ? nil : name.to_s.strip
      end

      def language
        code.split("-").first
      end

      # "pt-BR": value of <html lang> and hreflang.
      def bcp47
        parts = code.split("-")
        rest = parts.drop(1).map do |part|
          if part.length == 2 then part.upcase
          elsif part.length == 4 then part.capitalize
          else part
          end
        end
        ([parts.first] + rest).join("-")
      end

      # "pt_BR": value of og:locale.
      def og
        bcp47.tr("-", "_")
      end

      def label
        name || NATIVE_NAMES[code] || NATIVE_NAMES[language] || bcp47
      end

      # Picks the key of assets/json/datelang.json (e.g. "pt_BR"): exact match, then the same
      # language ("pt_PT"), then English.
      def datelang_key(keys)
        return og if keys.include?(og)

        prefix = DATELANG_ALIASES.fetch(language, language)
        keys.find { |key| key.start_with?("#{prefix}_") } || "en_US"
      end

      def to_h(datelang_keys = [])
        {
          "code" => code,
          "bcp47" => bcp47,
          "og" => og,
          "label" => label,
          "language" => language,
          "datelang_key" => datelang_key(datelang_keys)
        }
      end
    end

    # The code of the language of the root files: layout.language.default, else the old
    # default.lang key, else English. `generic` is the content of _data/generic.yml.
    def self.default_code(generic)
      [dig_hash(generic, "layout", "language", "default"), dig_hash(generic, "default", "lang")].each do |value|
        code = Language.normalize(value)
        return code if code
      end
      FALLBACK_DEFAULT
    end

    # Every language of the site, the default first: default + layout.language.available.
    # A { code:, name: } entry for the default in `available` keeps its name.
    def self.site_languages(generic, &on_invalid)
      listed = parse_languages(dig_hash(generic, "layout", "language", "available"), &on_invalid)
      code = default_code(generic)
      default = listed.find { |lang| lang.code == code } || Language.new(code)
      [default] + listed.reject { |lang| lang.code == code }
    end

    def self.dig_hash(hash, *keys)
      keys.reduce(hash) { |value, key| value.is_a?(Hash) ? value[key] : nil }
    end

    # Turns layout.language.available into a list of Language. Entries are strings or
    # { code: "pt-br", name: "Português" }. Invalid and repeated entries are skipped; the invalid
    # values are yielded so the caller can warn.
    def self.parse_languages(raw)
      return [] unless raw.is_a?(Array)

      seen = Set.new
      raw.each_with_object([]) do |entry, list|
        code_value, name = entry.is_a?(Hash) ? [entry["code"], entry["name"]] : [entry, nil]
        code = Language.normalize(code_value)
        if code.nil?
          yield code_value if block_given?
          next
        end
        next unless seen.add?(code)

        list << Language.new(code, name)
      end
    end
  end
end
