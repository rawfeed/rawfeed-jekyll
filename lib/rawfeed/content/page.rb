#encoding: utf-8

require "colorize"
require "json"
require_relative "../core/utils"

module Rawfeed
  class Page
    def self.page_create
      lang, ref = Rawfeed::Utils.lang_args
      array = Rawfeed::Utils.engineer(Rawfeed::CONFIG['PAGES_DIR'], 'Enter new page title:', 'page', lang: lang)
      puts ":: Creating new page: #{array[3]}"

      permalink = array[0].downcase.strip.gsub(' ', '-').gsub(/[^\w-]/, '')

      File.open(array[3], 'w') do |file|
        file.puts("---")
        file.puts("layout: page")
        file.puts("author: # \"Your Name\"")
        file.puts("title: #{array[0].to_json}")
        file.puts("ref: #{ref.to_json}") if ref
        file.puts("order: #number")
        file.puts("emoji: 😃 # Add an emoji to the page menu or leave it blank")
        file.puts("date: #{array[2]} -0300")
        file.puts("update_date: ")
        file.puts("in_menu: true")
        file.puts("published: false")
        file.puts("toc:")
        file.puts("  enable: false")
        file.puts("permalink: /#{permalink}/")
        file.puts("---")
        file.puts("")
        file.puts "<!-- Write from here your page !!! -->"
      end

      puts "[*] Created successfully!".green
      puts "[!] Note: Remember to set \"published\" to \"true\" to publish.".yellow
    end
  end
end
