#encoding: utf-8

require "colorize"
require "json"
require_relative "../core/utils"

module Rawfeed
  class Pixel
    def self.pixel_create
      lang, ref = Rawfeed::Utils.lang_args
      array = Rawfeed::Utils.engineer(Rawfeed::CONFIG['PIXELS_DIR'], 'Enter new pixel title:', 'pixel', lang: lang)

      puts "Creating new pixel: #{array[3]}"

      File.open(array[3], 'w') do |file|
        file.puts("---")
        file.puts("layout: pixels/post")
        file.puts("author: # \"Your Name\"")
        file.puts("title: #{array[0].to_json}")
        file.puts("ref: #{ref.to_json}") if ref
        file.puts("description: \"Description of your post\"")
        file.puts("image:")
        file.puts("  path: # /assets/images/pixels/example.jpg")
        file.puts("  caption: # Caption image")
        file.puts("  width: 100%")
        file.puts("toc:")
        file.puts("  enable: false")
        file.puts("date: #{array[2]} -0300")
        file.puts("---")
        file.puts("")
        file.puts "<!-- Write from here your post !!! -->"
      end

      puts "Created successfully!"
    end
  end
end

