require "open3"
require_relative "../build"

module Rawfeed
  # Tooling utilities providing specific CLI build and helper commands.
  # Handles asset minification, cache cleaning, and jekyll lifecycle wrapping.
  module Tools
    # Triggers asset minification (HTML, JS, and image files) within the build site folder.
    # @return [void]
    def self.minify
      Rawfeed::Build::Minifier.minify_all
    end

    # Cleans the Jekyll cache or the entire generated project.
    # @param args [Array<String>] Command line arguments (e.g., '--cache' or '--all').
    # @return [void]
    def self.clean(*args)
      if args.include?("--cache")
        Rawfeed::Build::Cleaner.clean_jekyll_cache
      elsif args.include?("--all")
        Rawfeed::Build::Cleaner.clean_project
      else
        puts "Missing argument.".red
        puts "Use one of:".yellow
        puts "  --all   → clean full project"
        puts "  --cache → clean only Jekyll cache"
        exit 1
      end
    end

    # Prints the CLI help documentation to standard output.
    # Exits cleanly.
    # @return [void]
    def self.help
      begin
        puts "rawfeed-jekyll - A batteries-included Jekyll framework and CLI".bold
        puts "\nUsage: rawfeed <command> [options]".yellow
        puts "\nCommands:".bold
        puts "  new <path>        Create a new rawfeed site"
        puts "                    Use '.' to create in current directory"
        puts "                    Add --force to override non-empty directory"
        puts "  install           Install dependencies (Bundle)"
        puts "  build [OPTIONS]   Build the site"
        puts "  serve [OPTIONS]   Run local development server"
        puts "  minify            Minify JS, HTML and images in _site/"
        puts "                    (requires ImageMagick for image minification)"
        puts "  backup            Create a backup of your site"
        puts "                    Options:"
        puts "                      -d, --destination PATH  Save backup to a specific directory"
        puts "                      -a, --append PATH       Add extra files/folders to backup"
        puts "  doctor [PATH]     Check url, baseurl, robots.txt, sitemap, broken links (needs _site/),"
        puts "                    contact form, comments and analytics settings"
        puts "  headers           Write HSTS, COOP, frame-ancestors... headers for Netlify, Cloudflare Pages,"
        puts "                    nginx and Caddy into headers/"
        puts "                    Options: -t TARGETS (netlify,cloudflare,nginx,caddy|all)  -o DIR  --preload"
        puts "                             --coep require-corp|credentialless  --frame-ancestors VALUE  -f"
        puts "  clean --cache     Clean Jekyll cache"
        puts "  clean --all       Clean entire project"
        puts "\nContent Generators:".bold
        puts "  create:draft      Create a draft for a post"
        puts "  create:page       Create a page"
        puts "  create:pixel      Create a post for pixel"
        puts "  restore:resume    Restore the resume page (CV)"
        puts "  restore:donate    Restore the donation page"
        puts "  restore:contact   Restore the contact page"
        puts "  restore:licenses  Restore the licenses page"
        puts "  post:draft        Opens a selector to move drafts to posting"
        puts "  lang:add CODE     Create the folders and data files of a language (e.g. pt-br)"
        puts "  lang:rm CODE      Delete every file of a language and turn it off (-y: do not ask)"
        puts "                    create:* and restore:* accept --lang CODE (create:* also --ref NAME)"
        puts "                    list:posts accepts --lang CODE"
        puts "\nTranslation with AI (Claude Code, Codex or OpenCode installed on this machine):".bold
        puts "  blog:translate    Translate the posts"
        puts "  page:translate    Translate the pages (never the index.md at the root)"
        puts "  config:translate  Translate the interface texts (_data/screen)"
        puts "  pixel:translate   Translate the pixels"
        puts "  translate         All of the above (--only posts,pages,pixels,data; --install-skill)"
        puts "                    Options:"
        puts "                      -a, --agent claude|codex|opencode  AI agent (required)"
        puts "                      -m, --model NAME     Default: haiku (claude), Luna (codex), a free model (opencode)"
        puts "                      -e, --effort LEVEL   low|medium|high. Default: medium. Not used by opencode"
        puts "                      -i, --ignore FILES   Files to skip, separated by commas (name, path or glob)"
        puts "                      -l, --lang CODE      Only this language"
        puts "                      -u, --update         Also redo translations whose source changed"
        puts "                      -n, --dry-run        List what would be translated, change nothing"
        puts "                      -y, --yes            Do not ask for confirmation"
        puts "  -a AGENT -lm      List the models of an agent (also: ai:models -a AGENT)"
        puts "  ai:status         Show which agents are installed and logged in"
        puts "\nLayout Commands:".bold
        puts "  home:about        Set the home page as the about page"
        puts "  home:blog         Set the home page as the weblog page"
        puts "  blog:enable       Enable the Blog"
        puts "  blog:disable      Disables the Blog, leaving only the pages"
        puts "  pixels:enable     Enable the Pixels"
        puts "  pixels:disable    Disables the Pixels, leaving only the pages"
        puts "\nOptions:".bold
        puts "  For Jekyll build/serve options, run:"
        puts "    rawfeed build --help"
        puts "    rawfeed serve --help"
        puts "\nFor more info: https://rawfeed.github.io/rawfeed-jekyll".cyan
      rescue Interrupt
        puts "\n[!] Approached by the user".yellow
        exit!
      end
    end

    # Runs `bundle install` to install ruby dependencies for the generated site.
    # @return [void]
    def self.install
      puts "Installing Ruby gems...".blue
      begin
          success = system("bundle install")
      rescue Interrupt
        puts "\n[!] Approached by the user".yellow
        exit!
      end

      if success
        puts "Dependencies installed successfully!".green
      else
        puts "[!] bundle install failed".red
        exit 1
      end
    end

    # Wraps the `jekyll build` command and passes along any specific arguments.
    # Overrides help text to say "rawfeed" instead of "jekyll".
    # @param args [Array<String>] Build arguments to pass to Jekyll.
    # @return [void]
    def self.build(*args)
      if args.include?("--help")
        output, = Open3.capture2(*["bundle", "exec", "jekyll", "build", "--help"])
        puts output.gsub(/jekyll/, "rawfeed")
      else
        begin
          cmd = ["bundle", "exec", "jekyll", "build"] + args
          run_jekyll(cmd)
        rescue Interrupt
          puts "\n[!] Approached by the user".yellow
          exit!
        end
      end
    end

    # Runs a Jekyll command and exits with its status, so CI and scripts see failures.
    # @param cmd [Array<String>] Command and arguments.
    # @param interruptible [Boolean] When true, a Ctrl+C stop (SIGINT) is a normal exit.
    # @return [void]
    def self.run_jekyll(cmd, interruptible: false)
      return if system(*cmd)

      status = $?
      # system returns nil when the command cannot be started (for example, bundle is missing).
      interrupted = interruptible && status && (status.termsig == 2 || status.exitstatus == 130)
      return if interrupted

      puts "[!] #{cmd.first(3).join(' ')} failed".red
      exit(status&.exitstatus&.nonzero? ? status.exitstatus : 1)
    end

    # Wraps the `jekyll serve` command and passes along any specific arguments.
    # Overrides help text to say "rawfeed" instead of "jekyll".
    # @param args [Array<String>] Serve arguments to pass to Jekyll.
    # @return [void]
    def self.serve(*args)
      if args.include?("--help")
        output, = Open3.capture2(*["bundle", "exec", "jekyll", "serve", "--help"])
        puts output.gsub(/jekyll/, "rawfeed")
      else
        begin
          cmd = ["bundle", "exec", "jekyll", "serve"] + args
          run_jekyll(cmd, interruptible: true)
        rescue Interrupt
          puts "\n[!] Approached by the user".yellow
          exit!
        end
      end
    end
  end
end

