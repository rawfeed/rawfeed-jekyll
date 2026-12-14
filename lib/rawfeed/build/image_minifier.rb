# frozen_string_literal: true

require "colorize"
require "fileutils"
require "open3"
require "set"

module Rawfeed
  module Build
    class ImageMinifier
      BUILD_DIR = "_site"
      QUALITY_JPEG = 75
      QUALITY_WEBP = 75
      QUALITY_AVIF = 50

      # Quoting for display only. Commands are run with argument arrays, never through a shell.
      def self.shell_escape(path)
        "'#{path.to_s.gsub("'", "'\\\\''")}'"
      end

      def self.minify_images(build_dir = BUILD_DIR)
        im = imagemagick_command
        unless im
          print_install_hint
          exit 1
        end

        puts "Minifying images...".yellow

        image_files = Dir.glob("#{build_dir}/assets/images/**/*.{jpg,jpeg,png}", File::FNM_CASEFOLD)

        if image_files.empty?
          puts "No images found."
          return
        end

        puts "Found #{image_files.length} images\n".cyan

        totals = { before: 0, after: 0, successful: 0, failed: 0 }
        generated = Set.new

        image_files.each do |file|
          result = minify_file(im, file, generated)
          totals[:before] += result[:before]
          totals[:after] += result[:after]
          totals[result[:ok] ? :successful : :failed] += 1
        end

        print_summary(totals)
        # Exit with an error only when nothing could be processed, so a broken ImageMagick fails the build.
        exit 1 if totals[:successful].zero? && totals[:failed].positive?
      end

      # Returns the ImageMagick command prefix, or nil when ImageMagick is not usable.
      # IM7 provides "magick"; older installs only have "convert".
      def self.imagemagick_command
        return ["magick"] if command_ok?(["magick", "-version"])
        return ["convert"] if command_ok?(["convert", "-version"]) && command_ok?(["identify", "-version"])

        nil
      end

      def self.command_ok?(argv)
        _out, _err, status = Open3.capture3(*argv)
        status.success?
      rescue Errno::ENOENT
        false
      end

      def self.print_install_hint
        puts "[!] Error: ImageMagick is not installed or not found in PATH".red
        puts "".red
        if RUBY_PLATFORM.include?("linux")
          if File.exist?("/etc/arch-release")
            puts "    Arch Linux: sudo pacman -S imagemagick".yellow
          else
            puts "    Ubuntu/Debian: sudo apt-get install imagemagick".yellow
          end
        elsif RUBY_PLATFORM.include?("darwin")
          puts "    macOS: brew install imagemagick".yellow
        elsif RUBY_PLATFORM.include?("mingw") || RUBY_PLATFORM.include?("mswin")
          puts "    Windows: https://imagemagick.org/script/download.php".yellow
        else
          puts "    See: https://imagemagick.org/script/download.php".yellow
        end
      end

      # Optimizes one image in place and writes its WebP and AVIF copies.
      # The WebP and AVIF files come from the original, not from the optimized copy.
      # The original is replaced only when the optimized file is smaller.
      def self.minify_file(im, file, generated)
        before = File.size(file)
        ext = File.extname(file)
        basename = File.basename(file, ext)
        dir = File.dirname(file)
        temp = File.join(dir, "#{basename}.min-tmp#{ext}")
        png = ext.casecmp?(".png")

        optimize_args = if png
                          ["-strip", "-auto-orient", "-define", "png:compression-level=9"]
                        else
                          ["-quality", QUALITY_JPEG.to_s, "-strip", "-auto-orient"]
                        end

        ok, err = run_convert(im, [file, *optimize_args, temp])
        unless ok && File.size?(temp)
          FileUtils.rm_f(temp)
          puts "  #{red_x} #{file} #{red("(failed to optimize: #{err.to_s.strip.lines.first.to_s.strip})")}"
          return { ok: false, before: before, after: before }
        end

        make_variant(im, file, File.join(dir, "#{basename}.webp"), QUALITY_WEBP, generated)
        make_variant(im, file, File.join(dir, "#{basename}.avif"), QUALITY_AVIF, generated)

        after = File.size(temp)
        if after < before
          FileUtils.mv(temp, file)
          puts "  #{green_checkmark} #{file} #{neutral("(#{format_bytes(before)} → #{format_bytes(after)})")}"
          { ok: true, before: before, after: after }
        else
          FileUtils.rm_f(temp)
          puts "  #{green_checkmark} #{file} #{neutral("(kept original: optimized copy is not smaller)")}"
          { ok: true, before: before, after: before }
        end
      end

      def self.make_variant(im, source, target, quality, generated)
        if generated.include?(target)
          puts "  [!] #{target} skipped: already written from another image with the same name".yellow
          return
        end

        ok, err = run_convert(im, [source, "-quality", quality.to_s, "-auto-orient", target])
        if ok
          generated << target
        else
          FileUtils.rm_f(target)
          puts "  [!] #{target} not written: #{err.to_s.strip.lines.first.to_s.strip}".yellow
        end
      end

      # Runs ImageMagick with an argument array (no shell), returning [success, stderr].
      def self.run_convert(im, args)
        _out, err, status = Open3.capture3(*im, *args)
        [status.success?, err]
      end

      def self.print_summary(totals)
        if totals[:successful].positive?
          saved = totals[:before] - totals[:after]
          puts ""
          puts "Images optimized: #{format_bytes(totals[:before])} → #{format_bytes(totals[:after])} (saved #{format_bytes(saved)})".bold.green
          puts "  Successful: #{totals[:successful]}, Failed: #{totals[:failed]}".cyan if totals[:failed].positive?
          puts ""
        elsif totals[:failed].positive?
          puts ""
          puts "No images were processed (#{totals[:failed]} failed)".red
          puts ""
        end
      end

      def self.format_bytes(bytes)
        if bytes >= 1_000_000
          "#{(bytes.to_f / 1_000_000).round(2)}MB"
        elsif bytes >= 1_000
          "#{(bytes.to_f / 1_000).round(2)}KB"
        else
          "#{bytes}B"
        end
      end

      def self.green_checkmark
        "✔".green
      end

      def self.red_x
        "✗".red
      end

      def self.neutral(text)
        text
      end

      def self.red(text)
        text.red
      end
    end
  end
end
