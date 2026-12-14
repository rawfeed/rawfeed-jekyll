# frozen_string_literal: true

require "fileutils"
require "pathname"
require "colorize"
require_relative "tools"

module Rawfeed
  # Command Line Interface (CLI) entry point for rawfeed-jekyll.
  # This class handles routing of commands passed from the "rawfeed" executable.
  class CLI
    # Namespaces that need a task after the colon, with an example task.
    TASK_NAMESPACES = {
      "create" => "draft", "restore" => "contact", "lang" => "add", "list" => "posts", "home" => "about",
      "post" => "draft", "blog" => "enable", "pixels" => "enable", "page" => "translate",
      "config" => "translate", "pixel" => "translate", "ai" => "status"
    }.freeze

    # Parses and executes the CLI command.
    # Exits the application if invalid commands are provided.
    #
    # @param args [Array<String>] The arguments passed from the shell.
    # @return [void]
    def self.run(args)
      if args.empty?
        Rawfeed::Tools.help
        return
      end

      first_arg = args.shift

      if %w[--help -h help].include?(first_arg)
        Rawfeed::Tools.help(args.first)
        return
      end

      if %w[--version -v version].include?(first_arg)
        puts "rawfeed #{Rawfeed::VERSION}"
        return
      end

      if first_arg == "update"
        require_relative "update"
        return Rawfeed::Update.run(args)
      end

      # rawfeed -a <agent> -lm: the models of an AI agent
      if %w[-a --agent].include?(first_arg)
        rest = [first_arg, *args]
        unless rest.any? { |arg| %w[-lm --list-models].include?(arg) }
          puts "[x] Use: rawfeed -a <claude|codex|opencode> -lm   (or a translate command, see rawfeed help)".red
          exit 1
        end
        Rawfeed::Translate.list_models(rest)
        return
      end

      if args == ["help"] || (args == ["--help"] && !%w[build serve preview jekyll].include?(first_arg))
        return Rawfeed::Tools.help(first_arg)
      end

      first_arg = "list:posts" if first_arg == "post:list"
      if first_arg == "ai" && args.first == "status"
        args.shift
        first_arg = "ai:status"
      end
      return Rawfeed::Translate.list_models(args) if first_arg == "ai" && args.any? { |arg| %w[-lm --list-models].include?(arg) }
      validate_args(first_arg, args)
      return Rawfeed::Tools.clean("--#{first_arg.split(':').last}") if %w[clean:all clean:cache].include?(first_arg)

      # Internal tools
      if %w[minify clean help new install build serve backup doctor headers preview test jekyll].include?(first_arg)
        case first_arg
        when "minify"
          Rawfeed::Tools.minify
        when "clean"
          Rawfeed::Tools.clean(*args)
        when "help"
          Rawfeed::Tools.help
        when "new"
          # The first argument is the path unless it is an option such as --force.
          site_path = (args.first && !args.first.start_with?("-") ? args.shift : "my-site")
          Rawfeed::Installer.create_new_site(site_path, *args)
        when "install"
          Rawfeed::Tools.install
        when "build"
          Rawfeed::Tools.build(*args)
        when "serve"
          Rawfeed::Tools.serve(*args)
        when "backup"
          Rawfeed::Backup.site(*args)
        when "doctor"
          Rawfeed::Doctor.run(args)
        when "preview"
          Rawfeed::Tools.preview(*args)
        when "test"
          Rawfeed::Tools.test
        when "jekyll"
          Rawfeed::Tools.jekyll(*args)
        when "headers"
          Rawfeed::Headers.run(args)
        end
        return
      end

      # Separate namespace and task for the main commands.
      namespace, task = first_arg.split(":", 2)
      if task.nil? && TASK_NAMESPACES.include?(namespace)
        puts "[x] #{namespace} needs a task, for example: rawfeed #{namespace}:#{TASK_NAMESPACES[namespace]}".red
        puts "    See: rawfeed help".yellow
        exit 1
      end

      case namespace
      when "create"
        case task
        when "draft" then Rawfeed::Draft.draft_create
        when "pixel" then Rawfeed::Pixel.pixel_create
        when "page"  then Rawfeed::Page.page_create
        else
          puts "Unknown create task: #{task}"
          exit 1
        end
      when "restore"
        case task
          when "donate" then Rawfeed::Donate.restore_page
          when "contact" then Rawfeed::Contact.restore_page
          when "licenses" then Rawfeed::Licenses.restore_page
          when "resume" then Rawfeed::Resume.restore_page
        else
          puts "Unknown restore task: #{task}"
          exit 1
        end
      when "translate"
        Rawfeed::Translate.run(args)
      when "ai"
        case task
        when "models" then Rawfeed::Translate.list_models(args)
        when "status" then Rawfeed::Translate.status
        else
          puts "Unknown ai task: #{task}"
          exit 1
        end
      when "lang"
        case task
        when "add" then Rawfeed::Lang.add(args)
        when "rm", "remove" then Rawfeed::Lang.remove(args)
        else
          puts "Unknown lang task: #{task}"
          exit 1
        end
      when "list"
        case task
        when "posts" then Rawfeed::PostList.display
        else
          puts "Unknown list task: #{task}"
          exit 1
        end
      when "home"
        case task
        when "about" then Rawfeed::Layout.home_about(true)
        when "blog"  then Rawfeed::Layout.home_blog
        else
          puts "Unknown home task: #{task}"
          exit 1
        end
      when "post"
        case task
        when "draft" then Rawfeed::Post.post
        else
          puts "Unknown post task: #{task}"
          exit 1
        end
      when "blog", "page", "config", "pixel"
        if task == "translate"
          kinds = { "blog" => %w[posts], "page" => %w[pages], "config" => %w[data], "pixel" => %w[pixels] }
          Rawfeed::Translate.run(args, kinds: kinds[namespace])
          return
        end
        if namespace != "blog"
          puts "Unknown #{namespace} task: #{task}"
          exit 1
        end

        case task
        when "enable"  then
          Rawfeed::Layout.blog_index(true)
          Rawfeed::Layout.tags_index(true)
          Rawfeed::Layout::change_yml("defaults", "published", true, "_posts")
          Rawfeed::Layout.change_yml("pagination", "enabled", true)
          puts "Blog enabled successfully!".green
        when "disable" then
          Rawfeed::Layout.blog_index(false)
          Rawfeed::Layout.tags_index(false)
          Rawfeed::Layout::change_yml("defaults", "published", false, "_posts")
          Rawfeed::Layout.change_yml("pagination", "enabled", false)
          puts "Blog disabled successfully!".green
        else
          puts "Unknown blog task: #{task}"
          exit 1
        end
      when "pixels"
        case task
        when "enable"  then
          Rawfeed::Layout.pixels_index(true)
          Rawfeed::Layout::change_yml("defaults", "published", true, "_pixels")
          puts "Pixels enabled successfully!".green
        when "disable" then
          Rawfeed::Layout.pixels_index(false)
          Rawfeed::Layout::change_yml("defaults", "published", false, "_pixels")
          puts "Pixels disabled successfully!".green
        else
          puts "Unknown pixels task: #{task}"
          exit 1
        end
      else
        puts "Unknown namespace or command: #{namespace || first_arg}"
        puts "Use:"
        puts "  rawfeed help"
        exit 1
      end
    end
    def self.validate_args(command, args)
      invalid = case command
                when "minify", "install", "test", "clean:cache", "clean:all",
                     "home:about", "home:blog", "blog:enable", "blog:disable",
                     "pixels:enable", "pixels:disable", "ai:status"
                  args
                when "clean"
                  args - %w[--cache --all]
                when "new"
                  args.drop(args.first && !args.first.start_with?("-") ? 1 : 0) - ["--force"]
                when "post:draft", "list:posts"
                  names = command == "list:posts" ? %w[lang tag date] : %w[lang]
                  Rawfeed::Utils.cli_options(args, names).last
                else
                  []
                end
      return if invalid.empty?

      warn "Unexpected argument #{invalid.first.inspect}. See rawfeed help #{command}."
      exit 1
    end
  end
end
