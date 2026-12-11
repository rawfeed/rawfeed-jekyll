require "rawfeed/root"
require "fileutils"
require "set"
require "time"
require "colorize"

module Rawfeed
  class Backup
    DEFAULT_FOLDERS = %w[assets pub .vscode _posts _drafts _pages _pixels _data blog pixels].freeze
    STATIC_FILES = %w[_config.yml index.md 404.html robots.txt CNAME Gemfile].freeze
    DYNAMIC_EXTENSIONS = %w[.sh .py .rb .bat .ps1].freeze
    GOOGLE_PATTERN = /^google.*\.html$/.freeze
    # Default destination: a git-ignored folder, so a backup is never published or committed by accident.
    DEFAULT_DESTINATION = "tmp".freeze

    def self.site(*args)
      project_root = "."
      gemspec_path = File.join(project_root, "rawfeed.gemspec")

      if File.exist?(gemspec_path)
        puts "[!] Not allowed to create backup from gem source directory (rawfeed.gemspec found)".red
        exit 1
      end

      options = parse_options(args)
      destination = options[:destination] || File.join(project_root, DEFAULT_DESTINATION)
      append_paths = options[:append] || []

      FileUtils.mkdir_p(destination) if options[:destination].nil?

      unless Dir.exist?(destination)
        puts "[!] Destination directory does not exist: #{destination}".red
        exit 1
      end

      backup_filename = "backup-#{Time.now.strftime('%Y-%m-%d_%H-%M-%S')}.zip"
      backup_path = File.join(destination, backup_filename)

      begin
        create_backup(project_root, backup_path, append_paths)
        puts "[✓] Backup created successfully: #{backup_path}".green
      rescue StandardError, LoadError => e
        puts "[!] Error creating backup: #{e.message}".red
        exit 1
      end
    end

    private

    # Reads -d/--destination and -a/--append. Each option needs a value that is not another option.
    def self.parse_options(args)
      options = { destination: nil, append: [] }
      i = 0

      while i < args.length
        flag = args[i]
        if ["--destination", "-d", "--append", "-a"].include?(flag)
          value = args[i + 1]
          if value.nil? || value.start_with?("-")
            puts "[!] Option #{flag} needs a value".red
            exit 1
          end
          if %w[--destination -d].include?(flag)
            options[:destination] = value
          else
            options[:append] << value
          end
          i += 2
        else
          i += 1
        end
      end

      options
    end

    def self.create_backup(project_root, backup_path, append_paths)
      require "zip"
      @added = Set.new
      Zip::File.open(backup_path, Zip::File::CREATE) do |zipfile|
        # Add default folders
        DEFAULT_FOLDERS.each do |folder|
          folder_path = File.join(project_root, folder)
          add_folder_to_zip(zipfile, folder_path, folder) if Dir.exist?(folder_path)
        end

        # Add static files
        STATIC_FILES.each do |file|
          file_path = File.join(project_root, file)
          add_file_to_zip(zipfile, file_path, file) if File.exist?(file_path)
        end

        # Add dynamic files
        add_dynamic_files_to_zip(zipfile, project_root)

        # Add append paths (only inside the project)
        append_paths.each do |path|
          full_path = safe_project_path(project_root, path)
          if full_path.nil?
            puts "[!] Skipped #{path}: it must be inside the project folder".yellow
          elsif File.directory?(full_path)
            add_folder_to_zip(zipfile, full_path, path)
          elsif File.exist?(full_path)
            add_file_to_zip(zipfile, full_path, path)
          else
            puts "[!] Warning: Path not found: #{path}".yellow
          end
        end
      end
    end

    # Returns the expanded path when it is inside project_root, nil otherwise.
    def self.safe_project_path(project_root, path)
      root = File.realpath(project_root)
      candidate = File.expand_path(path, root)
      return nil unless candidate == root || candidate.start_with?("#{root}/")
      return nil if File.symlink?(candidate)

      candidate
    rescue Errno::ENOENT
      nil
    end

    def self.add_dynamic_files_to_zip(zipfile, project_root)
      Dir.glob(File.join(project_root, "*")).each do |path|
        next unless File.file?(path)
        next if File.symlink?(path)

        basename = File.basename(path)
        ext = File.extname(path)

        # Check if it's a dynamic file (has one of the extensions or matches google*.html)
        if DYNAMIC_EXTENSIONS.include?(ext) || GOOGLE_PATTERN.match?(basename)
          add_file_to_zip(zipfile, path, basename)
        end
      end
    end

    # Adds every regular file below folder_path, including dotfiles such as .htaccess.
    def self.add_folder_to_zip(zipfile, folder_path, zip_path)
      Dir.glob(File.join(folder_path, "**", "*"), File::FNM_DOTMATCH).each do |file|
        next if %w[. ..].include?(File.basename(file))
        next unless File.file?(file)
        next if File.symlink?(file)

        relative_path = File.join(zip_path, file.delete_prefix(folder_path).delete_prefix("/"))
        add_file_to_zip(zipfile, file, relative_path)
      end
    end

    # Adds one file once. Duplicate entry names (for example, a path appended twice) are skipped.
    def self.add_file_to_zip(zipfile, file_path, zip_path)
      return if @added.include?(zip_path)

      @added << zip_path
      zipfile.add(zip_path, file_path)
    end
  end
end
