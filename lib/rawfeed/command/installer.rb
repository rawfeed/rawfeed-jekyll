require "fileutils"
require "colorize"
require "rawfeed/root"

module Rawfeed
  class Installer
    def self.gem_root
      if defined?(Gem) && Gem.loaded_specs["rawfeed"]
        Gem.loaded_specs["rawfeed"].full_gem_path
      else
        Rawfeed::ROOT
      end
    end

    # Generic function to copy files or folders
    # If dest is a nested directory, it automatically creates the parent directories.
    # With force, existing destination items are moved to a backup folder first, never deleted.
    def self.copy_items(items, dest_path, force = false, backup_dir = nil)
      items.each do |src, dest_rel|
        dest = File.join(dest_path, dest_rel)

        if File.exist?(src) || Dir.exist?(src)
          if force && (File.exist?(dest) || File.symlink?(dest))
            backup_dir ||= make_backup_dir(dest_path)
            backup_target = File.join(backup_dir, dest_rel)
            FileUtils.mkdir_p(File.dirname(backup_target))
            FileUtils.mv(dest, backup_target)
            puts "Moved existing #{dest_rel} to #{backup_target}".yellow
          end

          # Creates parent directory if it doesn't exist.
          FileUtils.mkdir_p(File.dirname(dest))
          FileUtils.cp_r(src, dest)
        else
          puts "Warning: #{src} not found".yellow
        end
      end
      backup_dir
    end

    # Creates a timestamped folder inside the site to keep items replaced by --force.
    def self.make_backup_dir(dest_path)
      stamp = Time.now.strftime("%Y%m%d%H%M%S")
      File.join(dest_path, "rawfeed-backup-#{stamp}").tap { |dir| FileUtils.mkdir_p(dir) }
    end

    # True when the target folder is the gem itself or one of its folders (copying would delete the source).
    def self.inside_gem?(target, gem_dir)
      target = File.expand_path(target)
      source = File.expand_path(gem_dir)
      target == source || target.start_with?("#{source}/")
    end

    def self.create_new_site(path, *args)
      force = args.include?("--force")

      # Normalize path
      path = "." if path.nil? || path.empty?
      actual_path = File.expand_path(path)

      if inside_gem?(actual_path, gem_root)
        puts "Refusing to create a site inside the rawfeed gem itself: #{actual_path}".red
        exit 1
      end

      if File.exist?(actual_path) && !File.directory?(actual_path)
        puts "#{path} exists and is not a directory.".red
        exit 1
      end

      # Check if directory exists and is not empty
      if Dir.exist?(actual_path)
        entries = Dir.entries(actual_path) - [".", ".."]

        if entries.any? && !force
          puts "Directory #{path} is not empty!".red
          puts "Use the --force flag to proceed: rawfeed new #{path} --force".yellow
          exit 1
        end
      else
        FileUtils.mkdir_p(actual_path)
      end

      gem_dir = gem_root

      # --- files and folders to copy ---
      items_to_copy = [
        [File.join(gem_dir, "Gemfile"), "Gemfile"],
        [File.join(gem_dir, "package.json"), "package.json"],
        [File.join(gem_dir, "_config.yml"), "_config.yml"],
        [File.join(gem_dir, "index.md"), "index.md"],
        [File.join(gem_dir, "404.html"), "404.html"],
        [File.join(gem_dir, ".gitignore"), ".gitignore"],
        [File.join(gem_dir, ".gitlab/ci/gitlab-pages.yml"), ".gitlab/ci/gitlab-pages.yml"],
        [File.join(gem_dir, ".github/workflows/github-pages.yml.disabled"), ".github/workflows/github-pages.yml.disabled"],
        [File.join(gem_dir, ".editorconfig"), ".editorconfig"],
        [File.join(gem_dir, ".hidden"), ".hidden"],
        [File.join(gem_dir, "robots.txt"), "robots.txt"],

        [File.join(gem_dir, "_data"), "_data"],
        [File.join(gem_dir, "_posts"), "_posts"],
        [File.join(gem_dir, "_pages"), "_pages"],
        [File.join(gem_dir, "_pixels"), "_pixels"],
        [File.join(gem_dir, "blog"), "blog"],
        [File.join(gem_dir, "pixels"), "pixels"],
        [File.join(gem_dir, "assets/images"), "assets/images"]
      ]

      backup_dir = copy_items(items_to_copy, actual_path, force)
      if backup_dir
        puts "Previous files were kept in #{backup_dir}. Delete that folder when you no longer need them.".yellow
      end

      # --- Bundle config set ---
      puts <<~MSG.yellow.bold
        To silence rubyzip post-install messages, run:

          bundle config set --local ignore_messages true
      MSG

      # --- Gemfile --- DEPRECATED - Using the dev's Gemfile
      # gemfile_dest = File.join(actual_path, "Gemfile")
      # create_gemfile(actual_path) unless File.exist?(gemfile_dest)

      # --- final ---
      puts "New rawfeed site created at #{path}".green
    end

    # DEPRECATED - Using the dev's Gemfile
    # def self.create_gemfile(path)
    #   content = <<~GEMFILE
    #     # frozen_string_literal: true
    #     source "https://rubygems.org"

    #     ## [ rawfeed ] Do not modify this block unless you know what you are doing.
    #     if ENV["RAWFEED_DEV_PATH"] && File.directory?(ENV["RAWFEED_DEV_PATH"])
    #       gem "rawfeed", path: ENV["RAWFEED_DEV_PATH"]
    #     else
    #       ## --- To update rawfeed-jekyll, simply update the version here ---
    #       gem "rawfeed", "~> #{Rawfeed::VERSION}"
    #     end

    #     # Core
    #     gem "jekyll", ">= 4.0", "< 5.0"
    #     gem "rake", "~> 13.0"

    #     # Jekyll plugins
    #     gem "jekyll-sitemap", "~> 1.4"
    #     gem "jekyll-feed", "~> 0.17.0"
    #     gem "jekyll-archives", "~> 2.3.0"
    #     gem "jekyll-paginate-v2", "~> 3.0.0"

    #     # Utilities
    #     gem "colorize", "~> 1.1.0"
    #     gem "logger", "~> 1.4"
    #     gem "rubyzip", "~> 2.3", require: "zip"

    #     # Build and minification
    #     gem "uglifier", "~> 4.2.0"

    #     ## Place your plugins here.
    #     # group :jekyll_plugins do
    #     # end

    #     # Windows and JRuby
    #     platforms :windows, :jruby do
    #       gem "tzinfo", "~> 1.2"
    #       gem "tzinfo-data"
    #     end

    #     # Windows file watcher
    #     gem "wdm", "~> 0.1.1", platforms: [:windows]

    #     # Lock `http_parser.rb` gem to `v0.6.x` on JRuby builds since newer versions of the gem
    #     # do not have a Java counterpart.
    #     gem "http_parser.rb", "~> 0.6.0", :platforms => [:jruby]
    #   GEMFILE

    #   File.write(File.join(path, "Gemfile"), content)
    #   puts "Gemfile created at #{path}".green
    # end
  end
end
