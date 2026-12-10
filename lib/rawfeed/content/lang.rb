# frozen_string_literal: true

require "colorize"
require "fileutils"
require "json"
require "yaml"
require_relative "../core/utils"

module Rawfeed
  # `rawfeed lang:add <code>`: creates the folders and files of a new language and turns it on in
  # _data/generic.yml.
  class Lang
    FOLDERS = %w[_posts _pages _pixels _drafts].freeze

    def self.add(args)
      code = Rawfeed::I18n::Language.normalize(args.reject { |a| a.start_with?("-") }.first)
      if code.nil?
        puts "[x] Usage: rawfeed lang:add <code>   (for example: pt-br, en-us, es-es)".red
        exit 1
      end

      default = Rawfeed::Utils.languages.first
      if code == default
        puts "[x] #{code} is the default language (layout.language.default): its files stay at the root.".red
        exit 1
      end

      FOLDERS.each { |dir| Rawfeed::Utils.create_directory(File.join(".", dir, code)) }
      copy_screen(code)
      copy_pages(code)
      enable(code)
      puts "[!] Translate the copied files in _pages/#{code}/ and _data/screen/#{code}/.".yellow
    end

    # Interface texts: _data/screen/*.yml -> _data/screen/<code>/
    def self.copy_screen(code)
      source = File.join(Rawfeed::CONFIG['RESUME_DIR'], "screen")
      return unless File.directory?(source)

      target = File.join(source, code)
      Rawfeed::Utils.create_directory(target)
      Dir.glob(File.join(source, "*.yml")).sort.each { |file| copy(file, File.join(target, File.basename(file))) }
    end

    # Pages (and the home page) are the starting point of the translation. Without them the menu
    # of the new language would be empty. Posts are not copied.
    def self.copy_pages(code)
      target = File.join(Rawfeed::CONFIG['PAGES_DIR'], code)
      Dir.glob(File.join(Rawfeed::CONFIG['PAGES_DIR'], "*.{md,markdown,html}")).sort.each do |file|
        copy(file, File.join(target, File.basename(file)))
      end

      home = %w[index.md index.markdown].find { |name| File.file?(name) }
      copy(home, File.join(target, home)) if home
    end

    def self.copy(source, destination)
      return puts("[!] #{destination} already exists, kept".yellow) if File.exist?(destination)

      FileUtils.cp(source, destination)
      puts ":: Copied #{source} -> #{destination}".green
    end

    def self.enable(code, path = File.join(Rawfeed::CONFIG['RESUME_DIR'], "generic.yml"))
      if Rawfeed::Utils.languages.include?(code)
        puts "[*] #{code} is already in layout.language.available".green
        return
      end

      text = File.file?(path) ? File.read(path, encoding: "UTF-8") : ""
      data = Rawfeed::Utils.generic_data(path)
      list = Array(Rawfeed::I18n.dig_hash(data, "layout", "language", "available"))
      list = [Rawfeed::I18n.default_code(data)] if list.empty?
      line = "available: [#{(list + [code]).map(&:to_json).join(', ')}]"

      updated = with_available(text, line, Rawfeed::I18n.default_code(data))
      if updated && valid?(updated, data, code)
        File.write(path, updated)
        puts "[*] #{code} added to layout.language.available in #{path}".green
      else
        puts "[!] Add this to #{path}, under layout > language:".yellow
        puts "    #{line}"
      end
    end

    # Edits the file line by line, so comments are kept. Returns nil when the layout of the file is
    # not the expected one.
    def self.with_available(text, line, default)
      lines = text.lines
      lines[-1] = "#{lines[-1]}\n" if lines.any? && !lines[-1].end_with?("\n")

      layout = lines.index { |l| l.match?(/\Alayout:\s*(#.*)?$/) }
      if layout.nil?
        return nil if lines.any? { |l| l.start_with?("layout:") }

        return "#{lines.join}\nlayout:\n  language:\n    default: #{default.to_json}\n    #{line}\n"
      end

      finish = ((layout + 1)...lines.size).find { |i| lines[i].match?(/\A[^\s#]/) } || lines.size
      language = ((layout + 1)...finish).find { |i| lines[i].match?(/\A\s+language:\s*(#.*)?$/) }
      if language.nil?
        lines.insert(layout + 1, "  language:\n", "    default: #{default.to_json}\n", "    #{line}\n")
        return lines.join
      end

      indent = "#{lines[language][/\A\s*/]}  "
      block = (language + 1)...finish
      existing = block.find { |i| lines[i].match?(/\A\s*available:\s*\[.*\]\s*(#.*)?$/) } ||
                 block.find { |i| lines[i].match?(/\A\s*#\s*available:\s*\[.*\]\s*$/) }
      if existing
        lines[existing] = "#{indent}#{line}\n"
      else
        after = block.find { |i| lines[i].match?(/\A\s*default:/) } || language
        lines.insert(after + 1, "#{indent}#{line}\n")
      end
      lines.join
    end

    # The edit must add the language and change nothing else.
    def self.valid?(text, before, code)
      after = YAML.safe_load(text, permitted_classes: [Date, Time])
      return false unless after.is_a?(Hash)
      return false unless Rawfeed::I18n.site_languages(after).map(&:code).include?(code)

      after.reject { |key, _| key == "layout" } == before.reject { |key, _| key == "layout" }
    rescue Psych::SyntaxError
      false
    end
  end
end
