# frozen_string_literal: true

require "cgi"
require "yaml"
require "date"
require "colorize"

module Rawfeed
  # `rawfeed doctor`: checks the settings of a site that are easy to get wrong and that only show up
  # after deploying. It reads the files of the project; it also reads _site/ when it exists.
  module Doctor
    Finding = Struct.new(:level, :area, :message)

    def self.load_yaml(path)
      return {} unless File.exist?(path)

      data = YAML.safe_load(File.read(path, encoding: "UTF-8"), permitted_classes: [Date, Time], aliases: true)
      data.is_a?(Hash) ? data : {}
    rescue Psych::SyntaxError => e
      { "__error__" => e.message }
    end

    # Returns the findings (level :ok, :warn or :error) for the site in `root`.
    def self.check(root = ".", checks: [])
      findings = []
      config = load_yaml(File.join(root, "_config.yml"))
      return [Finding.new(:error, "site", "_config.yml not found: run this command in the folder of your site")] if config.empty?
      return [Finding.new(:error, "site", "_config.yml is not valid YAML: #{config['__error__']}")] if config["__error__"]

      check_urls(config, findings)
      check_robots(root, config, findings)
      check_sitemap(root, config, findings)
      check_links(root, config, findings)
      check_head(root, findings)
      check_comments(root, findings)
      check_output(root, config, findings, checks) unless checks.empty?
      findings
    end

    def self.check_urls(config, findings)
      url = config["url"].to_s
      baseurl = config["baseurl"].to_s
      if url.empty?
        findings << Finding.new(:warn, "url", "url is empty in _config.yml: canonical links, social previews and the robots.txt Sitemap line need it (e.g. https://example.com)")
      elsif url !~ %r{\Ahttps?://[^/\s]+\z}
        findings << Finding.new(:error, "url", "url #{url.inspect} must be a scheme and host with no path or trailing slash (e.g. https://example.com)")
      elsif url.start_with?("http://") && url !~ %r{\Ahttp://(localhost|127\.0\.0\.1)}
        findings << Finding.new(:warn, "url", "url uses http://; use https:// for a public site")
      else
        findings << Finding.new(:ok, "url", "url is #{url}")
      end

      if baseurl.empty?
        findings << Finding.new(:ok, "baseurl", "baseurl is empty (site at the root of the domain)")
      elsif baseurl !~ %r{\A/[^/].*[^/]\z|\A/[^/]\z} || baseurl.include?(" ")
        findings << Finding.new(:error, "baseurl", "baseurl #{baseurl.inspect} must start with / and have no trailing slash (e.g. /my-site)")
      else
        findings << Finding.new(:ok, "baseurl", "baseurl is #{baseurl}")
      end
    end

    def self.check_robots(root, _config, findings)
      path = File.join(root, "robots.txt")
      unless File.exist?(path)
        findings << Finding.new(:warn, "robots", "robots.txt not found")
        return
      end
      text = File.read(path, encoding: "UTF-8")
      if text.include?("your_website_URL")
        findings << Finding.new(:error, "robots", "robots.txt still has the placeholder your_website_URL in its Sitemap line")
      elsif text.match?(/^\s*Disallow:\s*\/\s*$/)
        findings << Finding.new(:error, "robots", "robots.txt has 'Disallow: /': search engines are blocked from the whole site")
      else
        findings << Finding.new(:ok, "robots", "robots.txt found")
      end
      if text.match?(%r{^\s*Disallow:\s*/assets/(css|js)}i)
        findings << Finding.new(:warn, "robots", "robots.txt blocks /assets/css or /assets/js: search engines need them to render the pages")
      end
      has_sitemap = text.match?(/^\s*Sitemap:/i) || text.match?(/{{.*sitemap.*}}/i)
      findings << Finding.new(:warn, "robots", "robots.txt has no Sitemap line") unless has_sitemap
    end

    def self.check_sitemap(root, config, findings)
      plugins = Array(config["plugins"]) + Array(config["gems"])
      if plugins.include?("jekyll-sitemap")
        findings << Finding.new(:ok, "sitemap", "jekyll-sitemap is enabled")
      else
        findings << Finding.new(:warn, "sitemap", "jekyll-sitemap is not in plugins of _config.yml: sitemap.xml will not be made")
      end
      return unless File.directory?(File.join(root, "_site"))

      unless File.exist?(File.join(output_dir(root, config), "sitemap.xml"))
        findings << Finding.new(:warn, "sitemap", "_site/sitemap.xml not found: build the site first")
      end
    end

    # Internal links and images of the built site that point to a file that does not exist.
    def self.check_links(root, config, findings)
      site = output_dir(root, config)
      unless File.directory?(site)
        findings << Finding.new(:warn, "links", "_site/ not found: run `rawfeed build` to check for broken links")
        return
      end
      baseurl = config["baseurl"].to_s.chomp("/")
      broken = []
      Dir.glob(File.join(site, "**", "*.html")).sort.each do |file|
        html = File.read(file, encoding: "UTF-8").gsub(/<!--.*?-->|<(script|style|pre|code)\b.*?<\/\1>/mi, "")
        html.scan(/\b(?:href|src)\s*=\s*"([^"]*)"/i).flatten.each do |target|
          next if target.empty? || target.start_with?("#", "mailto:", "tel:", "data:", "javascript:") || target.match?(%r{\A([a-z][a-z0-9+.-]*:|//)}i)

          path = target.split(/[?#]/, 2).first.to_s
          next if path.empty?

          path = path.delete_prefix(baseurl) if path.start_with?("/") && !baseurl.empty?
          full = path.start_with?("/") ? File.join(site, path) : File.expand_path(path, File.dirname(file))
          full = File.expand_path(full)
          next unless full.start_with?(File.expand_path(site))

          full = CGI.unescape(full) unless File.exist?(full)
          ok = File.exist?(full) && (!File.directory?(full) || File.exist?(File.join(full, "index.html"))) ||
               File.exist?("#{full}.html")
          broken << "#{file.delete_prefix("#{site}/")}: #{target}" unless ok
        end
      end
      if broken.empty?
        findings << Finding.new(:ok, "links", "no broken internal links in _site/")
      else
        shown = broken.uniq.first(10)
        more = broken.uniq.size - shown.size
        findings << Finding.new(:error, "links", "#{broken.uniq.size} broken internal link(s):\n      #{shown.join("\n      ")}#{more.positive? ? "\n      ... and #{more} more" : ''}")
      end
    end

    def self.check_head(root, findings)
      head = (load_yaml(File.join(root, "_data/screen/head.yml"))["head"] || {})
      captcha = head["captcha"] || {}
      provider = captcha["provider"].to_s.strip.downcase
      apps_url = head.dig("google", "apps_script", "url").to_s.strip
      if provider.empty?
        findings << Finding.new(:ok, "contact", "contact form is off (head.captcha.provider is empty)")
      elsif !%w[fraud_defense turnstile].include?(provider)
        findings << Finding.new(:error, "contact", "head.captcha.provider #{provider.inspect} is not fraud_defense or turnstile")
      else
        key = captcha.dig(provider, "site_key").to_s.strip
        findings << Finding.new(:error, "contact", "head.captcha.#{provider}.site_key is empty: the form will not work") if key.empty?
        findings << Finding.new(:error, "contact", "head.google.apps_script.url is empty: the form has nowhere to send messages") if apps_url.empty?
        findings << Finding.new(:ok, "contact", "contact form: #{provider}, key and Apps Script URL set") unless key.empty? || apps_url.empty?
      end
      analytics = head.dig("google", "analytics") || {}
      if analytics["enable"] == true && analytics["id"].to_s.strip.empty?
        findings << Finding.new(:warn, "analytics", "Google Analytics is enabled but head.google.analytics.id is empty")
      end
    end

    def self.check_comments(root, findings)
      blog = load_yaml(File.join(root, "_data/screen/blog.yml")).dig("blog", "post", "comments") || {}
      provider = blog["provider"].to_s.strip.downcase
      case provider
      when "giscus"
        giscus = blog["giscus"] || {}
        missing = %w[repo repo_id category_id].select { |key| giscus[key].to_s.strip.empty? }
        if missing.empty?
          findings << Finding.new(:ok, "comments", "comments: giscus is set up")
        else
          findings << Finding.new(:warn, "comments", "comments: giscus is the provider but these are empty: #{missing.join(', ')}. No comment box is shown (fill them in, or ignore this if you do not want comments)")
        end
      when "disqus"
        if blog.dig("disqus", "shortname").to_s.strip.empty?
          findings << Finding.new(:warn, "comments", "comments: disqus is the provider but shortname is empty, so no comment box is shown")
        else
          findings << Finding.new(:ok, "comments", "comments: disqus is set up")
        end
      when ""
        findings << Finding.new(:ok, "comments", "comments are off")
      else
        findings << Finding.new(:error, "comments", "blog.post.comments.provider #{provider.inspect} is not giscus or disqus")
      end
    end

    def self.output_dir(root, config)
      File.expand_path(config.fetch("destination", "_site"), root)
    end

    def self.check_output(root, config, findings, checks)
      output = output_dir(root, config)
      return unless File.directory?(output)

      if checks.include?("--html") || checks.include?("--seo")
        Dir.glob(File.join(output, "**", "*.html")).sort.each do |file|
          html = File.read(file).gsub(/<!--.*?-->|<(script|style|pre|code)\b.*?<\/\1>/mi, "")
          name = file.delete_prefix("#{output}/")
          if checks.include?("--html")
            tags = html.scan(/<[a-z][^>]*>/i)
            ids = tags.filter_map { |tag| tag[/\s+id\s*=\s*["']([^"']+)["']/i, 1] }
            ids.tally.each do |id, count|
              findings << Finding.new(:error, "html", "#{name}: duplicate ID #{id}") if count > 1
            end
            if tags.any? { |tag| tag.match?(/\A<img\b/i) && !tag.match?(/\s+alt\s*=/i) }
              findings << Finding.new(:error, "html", "#{name}: image missing alt")
            end
          end
          if checks.include?("--seo") && html.match?(/<meta\b[^>]*name=["']robots["']/i) && !html.match?(/<meta\b[^>]*noindex/i)
            links = html.scan(/<link\b[^>]*rel=["']canonical["'][^>]*>/i)
            href = links.one? && links.first[/\bhref=["']([^"']+)["']/i, 1]
            if !href || (!config["url"].to_s.empty? && !href.match?(%r{\Ahttps?://}i))
              findings << Finding.new(:warn, "seo", "#{name}: expected one valid canonical URL")
            end
          end
        end
      end

      return unless checks.include?("--assets")
      Dir.glob(File.join(output, "**", "*.{css,js}")).sort.each do |file|
        map = File.read(file).scan(%r{sourceMappingURL=([^\s*]+)}).flatten.last
        next if !map || map.match?(%r{\A(?:[a-z][a-z0-9+.-]*:|//)}i)

        path = if map.start_with?("/")
                 File.join(output, map.delete_prefix(config["baseurl"].to_s))
               else
                 File.expand_path(map, File.dirname(file))
               end
        unless File.file?(path)
          findings << Finding.new(:warn, "assets", "#{file.delete_prefix("#{output}/")}: missing source map #{map}")
        end
      end
    end

    def self.run(args = [])
      args = args.dup
      root = args.first && !args.first.start_with?("-") ? args.shift : "."
      flags = %w[--html --assets --seo --all]
      if args.any? { |arg| !flags.include?(arg) }
        warn "Usage: rawfeed doctor [PATH] [--html] [--assets] [--seo] [--all]"
        exit 1
      end
      checks = args.include?("--all") ? flags.first(3) : args
      findings = checks.empty? ? check(root) : check(root, checks: checks)
      marks = { ok: "[ok]".green, warn: "[!] ".yellow, error: "[x] ".red }
      findings.each { |f| puts "#{marks[f.level]} #{f.area}: #{f.message}" }
      errors = findings.count { |f| f.level == :error }
      warnings = findings.count { |f| f.level == :warn }
      puts "\n#{errors} error(s), #{warnings} warning(s)."
      exit 1 if errors.positive?
    end
  end
end
