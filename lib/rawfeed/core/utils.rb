require "colorize"
require "time"
require "yaml"
require_relative "language"

module Rawfeed
  CONFIG = {
    'DRAFTS_DIR' => File.join(".", "_drafts"),
    'POSTS_DIR' => File.join(".", "_posts"),
    'PIXELS_DIR' => File.join(".", "_pixels"),
    'PAGES_DIR' => File.join(".", "_pages"),
    'RESUME_DIR' => File.join(".", "_data"),
    'CONFIG_YML' => File.join(".", "_config.yml"),
    'markdown_extension' => "md"
  }

  # Utility methods for the Rawfeed framework.
  # Provides helper functionality such as directory creation, slug generation,
  # date formatting, user prompts, and file payload compilation.
  class Utils
    # Languages from layout.language.available in _data/generic.yml, as normalized codes.
    # Empty when the file or the key is missing.
    #
    # @param generic_yml [String] path of generic.yml
    # @return [Array<String>]
    def self.languages(generic_yml = File.join(CONFIG['RESUME_DIR'], "generic.yml"))
      return [] unless File.file?(generic_yml)

      data = YAML.safe_load_file(generic_yml, permitted_classes: [Date, Time]) || {}
      raw = data.dig("layout", "language", "available") if data.is_a?(Hash)
      Rawfeed::I18n.parse_languages(raw).map(&:code)
    rescue Psych::SyntaxError, SystemCallError => e
      puts "[x] Could not read #{generic_yml}: #{e.message}".red
      exit 1
    end

    # Decides which language a new file belongs to.
    # With fewer than two languages configured, nothing changes (returns nil) and --lang is an
    # error. With two or more, no --lang means the default (first) language.
    #
    # @param requested [String, nil] value of --lang
    # @return [String, nil] language code, or nil when the site is not multi-language
    def self.resolve_lang(requested)
      langs = languages
      if langs.size < 2
        return nil if requested.nil?

        puts "[x] --lang needs two or more languages in layout.language.available (_data/generic.yml).".red
        exit 1
      end

      if requested.nil?
        puts "[!] No --lang given, using the default language: #{langs.first}".yellow
        return langs.first
      end

      code = Rawfeed::I18n::Language.normalize(requested)
      unless code && langs.include?(code)
        puts "[x] Unknown language #{requested.inspect}. Available: #{langs.join(', ')}".red
        exit 1
      end
      code
    end

    # Reads --lang and --ref from the command line. Returns [lang, ref]; lang is nil for a
    # single-language site.
    def self.lang_args(argv = ARGV)
      options, _rest = cli_options(argv, %w[lang ref])
      [resolve_lang(options[:lang]), options[:ref]]
    end

    # "_posts" + "pt-br" => "_posts/pt-br"; without a language the folder is unchanged.
    def self.lang_dir(base, lang)
      lang ? File.join(base, lang) : base
    end

    # Takes --name VALUE and --name=VALUE out of the arguments.
    #
    # @return [Array(Hash, Array)] the options (symbol keys) and the arguments that are left
    def self.cli_options(args, names)
      options = {}
      rest = []
      list = args.dup
      until list.empty?
        arg = list.shift
        name = names.find { |n| arg == "--#{n}" || arg.start_with?("--#{n}=") }
        if name.nil?
          rest << arg
          next
        end

        value = arg.include?("=") ? arg.split("=", 2).last : list.shift
        if value.nil? || value.empty? || value.start_with?("-")
          puts "[x] Option --#{name} needs a value".red
          exit 1
        end
        options[name.to_sym] = value
      end
      [options, rest]
    end

    # Safely creates a directory if it does not already exist.
    #
    # @param path [String] The path of the directory to create.
    # @return [void]
    def self.create_directory(path)
      unless File.directory?(path)
        FileUtils.mkdir_p(path)
        puts ":: Folder '#{path}', created!".green
      end
    end

    # Generates a URL-friendly slug from a string.
    # It converts the string to lowercase, strips whitespace, replaces spaces with
    # hyphens, and removes any non-word characters (except hyphens).
    #
    # @param parameter [String] The input string to sluggify.
    # @return [String] The generated slug.
    # Accents are removed ("Programação" -> "programacao"). Characters without an ASCII
    # equivalent are dropped, so the result may be empty; callers must check for that.
    def self.slug_generator(parameter)
      parameter.unicode_normalize(:nfkd).gsub(/\p{Mn}/, '')
               .downcase.strip
               .gsub(/\s+/, '-')
               .gsub(/[^a-z0-9_-]/, '')
               .gsub(/-+/, '-')
               .gsub(/\A-|-\z/, '')
    end

    # Generates a formatted datetime string.
    # Uses the 'date' environment variable if present, otherwise uses the current time.
    #
    # @param parameter [String] The strftime formatting string.
    # @return [String] The formatted time string.
    def self.datetime_generator(parameter)
      (ENV['date'] ? Time.parse(ENV['date']) : Time.now).strftime(parameter)
    rescue ArgumentError
      puts "[x] Error - date format must be YYYY-MM-DD, please check you typed it correctly!".red
      exit 1
    end

    # Prompts the user for a Yes/No confirmation.
    # Forces the user to input 'y' or 'n'.
    #
    # @param message [String] The message to display to the user.
    # @return [String] Returns 'y' or 'n' based on user input.
    def self.confirm(message)
      print "#{message} [y/n]: ".blue
      answer = read_answer
      until %w[y n].include?(answer)
        print "[!] Please type 'y' or 'n': ".yellow
        answer = read_answer
      end
      answer
    end

    # Reads one line from STDIN. End of input (for example, a closed pipe in CI) counts as "n".
    def self.read_answer
      line = STDIN.gets
      return "n" if line.nil?

      line.chomp.downcase
    end

    # Scaffolds a new content file (e.g., page, post) by asking the user for a title
    # and generating the required slug and dates.
    #
    # @param directory [String] The directory where the file will be saved.
    # @param message [String] The prompt message to ask the user for a title.
    # @param type [String] The type of content ('page' or other for time-prefixed files).
    # @return [Array<String>] An array containing [title, date, datetime, filename].
    def self.engineer(directory, message, type, lang: nil)
      directory = lang_dir(directory, lang)
      self.create_directory(directory)
      # abort("Rake aborted: #{directory} directory not found.") unless FileTest.directory?(directory)
      begin
        print "#{message}\n>>> ".blue
        title = STDIN.gets.to_s.chomp
      rescue Interrupt
        puts "\n[!] Approached by the user".yellow
        exit!
      end

      slug = slug_generator(title)
      if slug.empty?
        puts "[x] The title must contain at least one letter or digit without accents.".red
        exit 1
      end
      date     = datetime_generator('%Y-%m-%d')
      datetime = datetime_generator('%Y-%m-%d %R:%S')

      if type == 'page'
        filename = File.join(directory, "#{slug}.#{CONFIG['markdown_extension']}")
      else
        filename = File.join(directory, "#{date}-#{slug}.#{CONFIG['markdown_extension']}")
      end

      if File.exist?(filename)
        answer = confirm("#{filename} already exists. Do you want to overwrite?")
        abort("Action aborted by user!") if answer == 'n'
      end

      [title, date, datetime, filename]
    end
  end
end
