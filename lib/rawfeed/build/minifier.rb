# frozen_string_literal: true

require "colorize"
require_relative "image_minifier"
require_relative "picture_rewriter"

module Rawfeed
  module Build
    class Minifier
      BUILD_DIR = "_site"
      # Blocks whose whitespace and comments must survive minification.
      PRESERVED_BLOCK = %r{<(pre|code|textarea|svg|script|style)\b[^>]*>.*?</\1>}mi.freeze
      PLACEHOLDER = "\uE000".freeze

      def self.minify_javascript(build_dir = BUILD_DIR)
        begin
          require "uglifier"
        rescue LoadError
          puts "[!] Error: uglifier gem is required for minify feature".red
          puts "    Install it with: gem install uglifier".yellow
          puts "    Or add to your Gemfile: gem 'uglifier', '~> 4.2.0'".yellow
          exit 1
        end

        puts "Minifying JavaScript files...".yellow
        js_files = Dir.glob("#{build_dir}/assets/js/**/*.js")

        if js_files.empty?
          puts "No JavaScript files found."
          return
        end

        begin
          js_files.each do |file|
            content = read_utf8(file)
            minified = Uglifier.compile(content, harmony: true)
            write_atomic(file, minified)
          rescue StandardError => e
            raise "#{file}: #{e.message}"
          end
          puts "JavaScript minified successfully!".green
        rescue => e
          puts "Error minifying JavaScript: #{e.message}".red
          raise
        end
      end

      def self.minify_html(build_dir = BUILD_DIR)
        puts "Minifying HTML files...".yellow
        html_files = Dir.glob("#{build_dir}/**/*.html")

        if html_files.empty?
          puts "No HTML files found."
          return
        end

        begin
          html_files.each do |file|
            minified = minify_html_content(read_utf8(file))
            write_atomic(file, minified)
          rescue StandardError => e
            raise "#{file}: #{e.message}"
          end
          puts "HTML minified successfully!".green
        rescue => e
          puts "Error minifying HTML: #{e.message}".red
          raise
        end
      end

      # Removes comments and collapses whitespace, except inside PRESERVED_BLOCK elements.
      def self.minify_html_content(content)
        preserved = []
        text = content.gsub(PRESERVED_BLOCK) do |block|
          preserved << block
          "#{PLACEHOLDER}#{preserved.size - 1}#{PLACEHOLDER}"
        end

        text = text.gsub(/<!--.*?-->/m, "").gsub(/\s+/, " ").strip
        text.gsub(/#{PLACEHOLDER}(\d+)#{PLACEHOLDER}/) { preserved[Regexp.last_match(1).to_i] }
      end

      def self.read_utf8(file)
        File.read(file, encoding: "UTF-8")
      end

      # Writes to a temporary file first, so an interrupted run never leaves a half-written file.
      def self.write_atomic(file, content)
        tmp = "#{file}.tmp-#{Process.pid}"
        File.write(tmp, content, encoding: "UTF-8")
        File.rename(tmp, file)
      ensure
        File.delete(tmp) if tmp && File.exist?(tmp)
      end

      def self.minify_all(build_dir = BUILD_DIR, baseurl: site_baseurl)
        puts "Starting minify process...".cyan
        begin
          minify_javascript(build_dir)
          minify_images(build_dir)
          # After the images (their .webp/.avif copies must exist) and before the HTML is minified.
          rewrite_pictures(build_dir, baseurl: baseurl)
          minify_html(build_dir)
          puts "\n Minify completed successfully!\n".bold.green
        rescue => e
          puts "\n An error occurred during minify.\n".bold.red
          puts e.message.red
          exit 1
        end
      end

      def self.minify_images(build_dir = BUILD_DIR)
        ImageMinifier.minify_images(build_dir)
      end

      # Turns <img> tags that have a .avif/.webp copy into <picture> elements.
      def self.rewrite_pictures(build_dir = BUILD_DIR, baseurl: site_baseurl)
        count = PictureRewriter.rewrite_site(build_dir: build_dir, baseurl: baseurl)
        puts "Pictures: #{count} image(s) now offer AVIF/WebP.".green if count.positive?
      end

      def self.site_baseurl
        return "" unless File.exist?("_config.yml")

        require "date"
        require "yaml"
        config = YAML.safe_load(File.read("_config.yml", encoding: "UTF-8"), permitted_classes: [Date, Time], aliases: true)
        config.is_a?(Hash) ? config["baseurl"].to_s : ""
      rescue StandardError
        ""
      end
    end
  end
end

