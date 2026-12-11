# frozen_string_literal: true

require "cgi"

module Rawfeed
  module Build
    # Rewrites <img> tags in the HTML of _site/ into <picture> elements when the image has a
    # .avif or .webp copy next to it (made by ImageMinifier). Images with no copy stay untouched,
    # so a build without ImageMagick produces the same HTML as before.
    class PictureRewriter
      BUILD_DIR = "_site"
      PLACEHOLDER = ""
      # Content that must never be rewritten: code samples, scripts, comments and existing pictures.
      SKIPPED = %r{<!--.*?-->|<(pre|code|textarea|script|style|svg|picture)\b[^>]*>.*?</\1>}mi.freeze
      IMG = /<img\b(?:"[^"]*"|'[^']*'|[^>"'])*>/i.freeze
      SRC = /\ssrc\s*=\s*(?:"([^"]*)"|'([^']*)')/i.freeze
      RASTER = /\.(jpe?g|png)\z/i.freeze
      FORMATS = [["avif", "image/avif"], ["webp", "image/webp"]].freeze

      # Returns the number of <img> tags rewritten.
      def self.rewrite_site(build_dir: BUILD_DIR, baseurl: "")
        count = 0
        Dir.glob(File.join(build_dir, "**", "*.html")).each do |file|
          html = File.read(file, encoding: "UTF-8")
          result, changed = rewrite_html(html, file: file, build_dir: build_dir, baseurl: baseurl)
          next if changed.zero?

          File.write(file, result, encoding: "UTF-8")
          count += changed
        end
        count
      end

      # Returns [new_html, number_of_images_rewritten].
      def self.rewrite_html(html, file:, build_dir: BUILD_DIR, baseurl: "")
        kept = []
        text = html.gsub(SKIPPED) do |block|
          kept << block
          "#{PLACEHOLDER}#{kept.size - 1}#{PLACEHOLDER}"
        end

        changed = 0
        text = text.gsub(IMG) do |tag|
          picture = picture_for(tag, file, build_dir, baseurl)
          changed += 1 if picture
          picture || tag
        end
        [text.gsub(/#{PLACEHOLDER}(\d+)#{PLACEHOLDER}/) { kept[Regexp.last_match(1).to_i] }, changed]
      end

      def self.picture_for(tag, file, build_dir, baseurl)
        return nil if tag.match?(/\ssrcset\s*=/i)

        match = SRC.match(tag)
        return nil unless match

        src = match[1] || match[2]
        path_part = src.split(/[?#]/, 2).first.to_s
        return nil unless path_part.match?(RASTER)

        disk = disk_path(path_part, file, build_dir, baseurl)
        return nil unless disk

        sources = FORMATS.filter_map do |ext, mime|
          next unless File.file?(disk.sub(RASTER, ".#{ext}"))

          %(<source type="#{mime}" srcset="#{path_part.sub(RASTER, ".#{ext}")}">)
        end
        return nil if sources.empty?

        "<picture>#{sources.join}#{tag}</picture>"
      end

      # Maps the URL of an image to its file inside the build folder, or nil when it is external
      # or outside the build folder.
      def self.disk_path(url, file, build_dir, baseurl)
        return nil if url.match?(%r{\A([a-z][a-z0-9+.-]*:|//)}i)

        url = CGI.unescape(url.gsub("+", "%2B"))
        base = baseurl.to_s.chomp("/")
        root = File.expand_path(build_dir)
        full = if url.start_with?("/")
                 url = url.delete_prefix(base) unless base.empty?
                 File.expand_path(File.join(root, url))
               else
                 File.expand_path(url, File.dirname(File.expand_path(file)))
               end
        full.start_with?("#{root}/") ? full : nil
      end
    end
  end
end
