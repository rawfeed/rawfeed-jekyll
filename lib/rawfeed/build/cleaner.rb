# frozen_string_literal: true

require "fileutils"
require "colorize"

module Rawfeed
  module Build
    class Cleaner
      JEKYLL_CACHE_PATHS = [
        ".jekyll-metadata",
        ".jekyll-cache",
        "_site"
      ].freeze

      PROJECT_PATHS = [
        ".jekyll-metadata",
        ".jekyll-cache",
        "_site"
      ].freeze

      # Removes a path and stops with an error if it is still there (rm_rf would hide permission failures).
      def self.remove_path(path)
        FileUtils.rm_r(path)
      rescue SystemCallError => e
        puts "[!] Could not remove #{path}: #{e.message}".red
        exit 1
      end

      def self.clean_jekyll_cache
        puts "Cleaning Jekyll cache...".yellow
        deleted_paths = []

        JEKYLL_CACHE_PATHS.each do |path|
          if File.exist?(path) || Dir.exist?(path)
            remove_path(path)
            deleted_paths << path
          end
        end

        if deleted_paths.any?
          puts "Items successfully removed:".green
          deleted_paths.each { |path| puts "  - #{path}" }
        else
          puts "No items to clean."
        end
      end

      def self.clean_project
        puts "Cleaning up project directories and files...".yellow
        deleted_paths = []

        PROJECT_PATHS.each do |path|
          if File.exist?(path) || Dir.exist?(path)
            remove_path(path)
            deleted_paths << path
          end
        end

        if deleted_paths.any?
          puts "Items successfully removed:".green
          deleted_paths.each { |path| puts "  - #{path}" }
        else
          puts "No items to clean."
        end
      end
    end
  end
end
