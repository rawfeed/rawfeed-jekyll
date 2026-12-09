# frozen_string_literal: true

require "colorize"
require "fileutils"
require_relative "../core/utils"

module Rawfeed
  # `rawfeed lang:add <code>`: prepares the folders and data files of a new language.
  class Lang
    FOLDERS = %w[_posts _pages _drafts].freeze

    def self.add(args)
      rest = args.reject { |a| a.start_with?("-") }
      code = Rawfeed::I18n::Language.normalize(rest.first)
      if code.nil?
        puts "[x] Usage: rawfeed lang:add <code>   (for example: pt-br, en-us, es-es)".red
        exit 1
      end

      FOLDERS.each { |dir| Rawfeed::Utils.create_directory(File.join(".", dir, code)) }

      source = File.join(Rawfeed::CONFIG['RESUME_DIR'], "screen")
      target = File.join(source, code)
      if File.directory?(source)
        Rawfeed::Utils.create_directory(target)
        Dir.glob(File.join(source, "*.yml")).sort.each do |file|
          destination = File.join(target, File.basename(file))
          next puts("[!] #{destination} already exists, kept".yellow) if File.exist?(destination)

          FileUtils.cp(file, destination)
          puts ":: Copied #{file} -> #{destination}".green
        end
      end

      langs = Rawfeed::Utils.languages
      if langs.include?(code)
        puts "[*] #{code} is already in layout.language.available".green
      else
        puts "\n[!] Add it to _data/generic.yml (the first language is the default):".yellow
        puts "layout:\n  language:\n    available: #{(langs + [code]).to_json}"
      end
      puts "[!] Translate the copied _data/screen/#{code}/*.yml files; keys you remove fall back to the base files.".yellow
    end
  end
end
