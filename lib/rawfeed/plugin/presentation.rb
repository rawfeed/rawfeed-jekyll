# frozen_string_literal: true

require "json"

module Rawfeed
  module Presentation
    def rawfeed_theme_colors(colors)
      return "" unless colors.is_a?(Hash)

      rules = %w[light dark].filter_map do |mode|
        palette = colors.dig("palette", mode) || {}
        values = {
          "primary-color" => colors.dig("accent", mode), "bg-color" => palette["background"],
          "text-color" => palette["text"], "text-muted-color" => palette["muted"],
          "border-color" => palette["border"]
        }
        declarations = values.filter_map do |name, value|
          color = value.to_s.strip
          "--#{name}:#{color}" if color.match?(/\A#(?:[a-f0-9]{3}|[a-f0-9]{4}|[a-f0-9]{6}|[a-f0-9]{8})\z/i)
        end
        ":root[data-theme=\"#{mode}\"]{#{declarations.join(';')}}" unless declarations.empty?
      end
      rules.empty? ? "" : "<style>#{rules.join}</style>"
    end

    def rawfeed_social_icon(value)
      match = /\A(fa-brands|fa-solid)\s+fa-([a-z0-9-]+)\z/.match(value.to_s.strip)
      return "" unless match

      aliases, icons = Presentation.social_icons.fetch(match[1])
      definition = icons[aliases[match[2]]]
      return "" unless definition

      width, height, paths = definition
      body = Array(paths).map { |path| %(<path d="#{path}"/>) }.join
      %(<svg viewBox="0 0 #{width} #{height}" fill="currentColor" aria-hidden="true" focusable="false">#{body}</svg>)
    end

    def self.social_icons
      @social_icons ||= JSON.parse(File.read(File.join(__dir__, "social_icons.json")))
    end
  end
end

Liquid::Template.register_filter(Rawfeed::Presentation)

Jekyll::Hooks.register :site, :post_read do |site|
  next unless Jekyll.env == "production"

  runtime = %w[css/bootstrap.min.css js/bootstrap.bundle.min.js]
  prefix = "/assets/vendors/bootstrap-5.2.3/"
  site.static_files.reject! { |file| file.relative_path.start_with?(prefix) && !runtime.include?(file.relative_path.delete_prefix(prefix)) }
end

Jekyll::Hooks.register :site, :post_write do |site|
  bootstrap_css = File.join(site.dest, "assets/vendors/bootstrap-5.2.3/css/bootstrap.min.css")
  if File.file?(bootstrap_css)
    css = File.read(bootstrap_css)
    unless css.start_with?("@layer vendor, theme;")
      css = css.sub(/\A@charset "[^"]+";/, "")
      css = css.sub(%r{\s*/\*# sourceMappingURL=[^*]+\*/\s*\z}, "") if Jekyll.env == "production"
      File.write(bootstrap_css, "@layer vendor, theme;\n@layer vendor {#{css}\n}")
    end
  end
  if Jekyll.env == "production"
    %w[
      bootstrap-5.2.3/css/bootstrap.min.css
      bootstrap-5.2.3/js/bootstrap.bundle.min.js
      chartjs-4.6.3/chart.umd.js
    ].each do |asset|
      path = File.join(site.dest, "assets", "vendors", asset)
      next unless File.file?(path)

      contents = File.read(path).sub(%r{\s*(?:/\*# sourceMappingURL=[^*]+\*/|//# sourceMappingURL=[^\r\n]+)\s*\z}, "")
      File.write(path, contents)
    end
  end
  if ENV["RAWFEED_OPTIMIZE_BUILD"] == "1"
    Rawfeed::Build::Minifier.minify_all(site.dest, baseurl: site.config["baseurl"].to_s)
  end
end
