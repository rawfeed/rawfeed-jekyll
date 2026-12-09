# frozen_string_literal: true
require "json"
require "date"
require "jekyll"
require "rawfeed/root"

module Rawfeed
  module Datelang
    class Main < Liquid::Tag
      def initialize(tag_name, text, tokens)
        super
        @markup = text.strip
      end

      JSON_PATH = File.join(Rawfeed::ROOT, "assets", "json", "datelang.json")

      # Translations are read once per process; the file ships with the gem.
      def self.translations
        @translations ||= JSON.parse(File.read(JSON_PATH))
      end

      def render(context)
        site = context.registers[:site]
        page = context.registers[:page] || {}
        generic = site.data['generic'] || {}
        # With several languages the i18n plugin keeps one merged copy of generic.yml per language.
        by_lang = site.config.dig("rawfeed_i18n", "generic")
        generic = by_lang[page["lang_code"]] if by_lang && page["lang_code"] && by_lang[page["lang_code"]]

        return "[datelang error: datelang.json not found]" unless File.exist?(JSON_PATH)

        translations = self.class.translations
        locale = generic.dig("datelang", "lang") || "en_US"
        data = translations[locale] || translations["en_US"]

        args = parse_args(@markup, context)
        date_input = args[:date] || page["date"] || page[:date]
        format = args[:format] || generic.dig("datelang", "format") || "%b %-d, %Y"

        return "[datelang: no date]" unless date_input && date_input.to_s.strip != ""

        date = parse_date(date_input)
        return "[datelang: invalid date '#{date_input}']" unless date

        formatted = date.strftime(format)

        # Automatically detects month type based on format
        if format.include?("%B")
          replace_months(formatted, data, :full)
        else
          replace_months(formatted, data, :short)
        end
      end

      private

      def parse_args(text, context)
        args = {}

        # key:"quoted value" (may contain spaces), a quoted literal, or a bare Liquid expression
        tokens = text.scan(/\w+:"[^"]*"|\w+:\S+|"[^"]*"|\S+/)

        tokens.each do |tok|
          if (m = tok.match(/\A(\w+):(.*)\z/m))
            key, raw_val = m[1], m[2]
            if raw_val.start_with?('"') && raw_val.end_with?('"') && raw_val.length >= 2
              val = raw_val[1..-2]
            else
              val = Liquid::Template.parse("{{ #{raw_val} }}").render(context).strip
            end
            args[key.to_sym] = val
          elsif tok.start_with?('"') && tok.end_with?('"') && tok.length >= 2
            args[:date] = tok[1..-2]
          else
            rendered = Liquid::Template.parse("{{ #{tok} }}").render(context).strip
            args[:date] = rendered unless rendered.empty?
          end
        end

        args
      end

      def parse_date(input)
        case input
        when Date then input
        when Time then input.to_date
        else
          begin
            Date.parse(input.to_s)
          rescue ArgumentError
            nil
          end
        end
      end

      # Replaces English month names with the translation in one pass, so a translated
      # name is never matched again (for example "March" -> "Março" must not become "Marçoço").
      def replace_months(str, data, _type)
        full = data["months_full"] || []
        short = data["months_short"] || []
        map = {}

        (1..12).each do |i|
          map[Date::ABBR_MONTHNAMES[i]] = short[i] || full[i] if short[i] || full[i]
        end
        (1..12).each do |i|
          map[Date::MONTHNAMES[i]] = full[i] if full[i]
        end
        return str if map.empty?

        pattern = Regexp.union(map.keys.sort_by { |k| -k.length })
        str.gsub(pattern) { |match| map[match] }
      end
    end
  end
end

Liquid::Template.register_tag("datelang", Rawfeed::Datelang::Main)
