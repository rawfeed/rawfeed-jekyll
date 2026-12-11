#encoding: utf-8

require "colorize"
require "json"
require_relative "../core/utils"

module Rawfeed
  class Draft
    def self.draft_create
      lang, ref = Rawfeed::Utils.lang_args
      array = Rawfeed::Utils.engineer(Rawfeed::CONFIG['DRAFTS_DIR'], 'Enter new draft title:', 'draft', lang: lang)

      puts "Creating new draft: #{array[3]}"

      File.open(array[3], 'w') do |file|
        file.puts("---")
        file.puts("layout: blog/post")
        file.puts("author: # \"Your Name\"")
        file.puts("title: #{array[0].to_json}")
        file.puts("ref: #{ref.to_json}") if ref
        file.puts("description: \"Description of your post\"")
        file.puts("date: #{array[2]} -0300")
        file.puts("update_date: ")
        file.puts("comments: false")
        file.puts("toc:")
        file.puts("  enable: true")
        file.puts("categories: []")
        file.puts("tags: [tag1, tag2]")
        file.puts("---")
        file.puts("")
        file.puts "<!-- Write from here your post !!! -->"
      end

      puts "Created successfully!"
    end
  end
end
