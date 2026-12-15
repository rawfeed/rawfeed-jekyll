#encoding: utf-8

require "colorize"
require "fileutils"
require "rubygems"
require_relative "../core/utils"

module Rawfeed
  class Donate
    def self.restore_page
      lang, _ref = Rawfeed::Utils.lang_args
      pages_dir = Rawfeed::Utils.lang_dir(Rawfeed::CONFIG['PAGES_DIR'], lang)
      Rawfeed::Utils.create_directory(pages_dir)
      slug = "donate"
      filepath = File.join(pages_dir, "#{slug}.#{CONFIG['markdown_extension']}")

      # capture ctrl+c
      trap("INT") do
        puts "\n[!] Operation canceled by user (Ctrl+C).".yellow
        exit!
      end

      if File.exist?(filepath)
        answer = Rawfeed::Utils.confirm("#{filepath} already exists. Do you want to overwrite?")
        abort("Operation canceled by user.") if answer == 'n'
      end

      File.open(filepath, 'w') do |file|
        file.puts("---")
        file.puts("layout: donate")
        file.puts("author: # \"Your Name\"")
        file.puts("title: \"Donate\"")
        file.puts("order: 4")
        file.puts("emoji: ☕")
        file.puts("in_menu: true")
        file.puts("published: false")
        file.puts("toc:")
        file.puts("  enable: false")
        file.puts("permalink: /donate/")
        file.puts("---")
        file.puts("")
        file.puts "# Support the Project"
        file.puts ""
        file.puts "If this project helps you, consider supporting it."
        file.puts ""
        file.puts "Every contribution helps me to continue my work."
      end

      puts "[*] Restore donate #{filepath} successfully!".green
      puts "[!] Note: Remember to set \"published\" to \"true\" to publish.".yellow

    end
  end
end
