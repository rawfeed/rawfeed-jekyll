#encoding: utf-8

require "colorize"
require "fileutils"
require "pathname"
require "yaml"
require_relative "../core/utils"

module Rawfeed
  class Post
    def self.post
      drafts = Dir.glob(File.join(Rawfeed::CONFIG['DRAFTS_DIR'], "**", "*.#{Rawfeed::CONFIG['markdown_extension']}")).sort

      options, = Rawfeed::Utils.cli_options(ARGV, %w[lang])
      if options[:lang]
        folder = Rawfeed::Utils.lang_dir(Rawfeed::CONFIG['DRAFTS_DIR'], Rawfeed::Utils.resolve_lang(options[:lang]))
        drafts.select! { |file| File.expand_path(File.dirname(file)) == File.expand_path(folder) }
      end

      if drafts.empty?
        puts "No files found in #{Rawfeed::CONFIG['DRAFTS_DIR']}".yellow
        return
      end

      puts "Select the file to move:\n".cyan

      drafts.each_with_index do |file, index|
        puts "#{index + 1} - #{relative_to_drafts(file)}"
      end
      puts "#{drafts.size + 1} - move all"
      puts "#{drafts.size + 2} - cancel"
      print "\nEnter option number: ".cyan

      # capture ctrl+c
      trap("INT") do
        puts "\n[!] Operation canceled by user (Ctrl+C).".yellow
        exit!
      end

      choice = STDIN.gets.to_s.strip.to_i

      if choice == drafts.size + 1
        drafts.each { |file| move_file(file) }
        puts "\n[*] All drafts have been moved to #{Rawfeed::CONFIG['POSTS_DIR']}".green
      elsif choice == drafts.size + 2
        puts "\n[!] Operation canceled by user.".yellow
        exit 0
      elsif choice.between?(1, drafts.size)
        move_file(drafts[choice - 1])
      else
        puts "\n[x] Invalid option.".red
      end
    end

    def self.relative_to_drafts(file)
      Pathname.new(file).relative_path_from(Pathname.new(Rawfeed::CONFIG['DRAFTS_DIR'])).to_s
    end

    # Moves a draft to _posts, keeping its language folder (_drafts/pt-br/x.md -> _posts/pt-br/x.md).
    def self.move_file(file)
      relative = relative_to_drafts(file)
      destination = File.join(Rawfeed::CONFIG['POSTS_DIR'], relative)

      if File.exist?(destination)
        puts "[!] The file #{relative} already exists in #{Rawfeed::CONFIG['POSTS_DIR']}".yellow
        return
      end

      FileUtils.mkdir_p(File.dirname(destination))
      FileUtils.mv(file, destination)
      puts "[*] #{relative} moved to #{Rawfeed::CONFIG['POSTS_DIR']}".green
    end
  end

  # Post List
  class PostList
    def self.display
      directory_base = Rawfeed::CONFIG['POSTS_DIR']
      lang_opt, _rest = Rawfeed::Utils.cli_options(ARGV, %w[lang])
      pattern = File.join("**", "*.{md,markdown}")
      if lang_opt[:lang]
        # One language only: its folder, or the root files for the default language.
        directory_base = Rawfeed::Utils.lang_dir(directory_base, Rawfeed::Utils.resolve_lang(lang_opt[:lang]))
        pattern = "*.{md,markdown}"
      end
      posts = Dir.glob(File.join(directory_base, pattern))

      filters, = Rawfeed::Utils.cli_options(ARGV, %w[tag date lang])
      filter_tag = filters[:tag]&.downcase
      filter_date = filters[:date]

      puts "\n" + "Blog Posts List".bold.blue
      puts "Filters: Tag: #{filter_tag || 'None'} | Date: #{filter_date || 'None'}".cyan
      puts "-" * 90

      posts.sort.reverse_each do |file|
        begin
          content = File.read(file)
          if content =~ /\A(---\s*\n.*?\n?)^((---|\.\.\.)\s*$\n?)/m
            data = YAML.safe_load($1, permitted_classes: [Time, Date])

            title     = data['title'] || "No Title"
            published = data['published'] != false ? "YES".green : "NO ".red
            tags      = data['tags'] || []
            date      = data['date'].to_s.split(' ').first || "No Date"

            next if filter_tag && !tags.map(&:downcase).include?(filter_tag)
            next if filter_date && !date.start_with?(filter_date)

            tag_list = tags.empty? ? "none" : tags.join(", ")
            # Pad before coloring: the color codes would count as width and break the columns.
            puts "#{date.ljust(12).cyan} | #{published} | #{title[0..28].ljust(30)} | #{tag_list.magenta}"
          end
        rescue => e
          puts "[x] Error reading #{file}: #{e.message}".red
        end
      end
      puts "-" * 90
    end
  end
end
