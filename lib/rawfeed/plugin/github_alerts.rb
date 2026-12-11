# frozen_string_literal: true

require "cgi"
require "jekyll"

module Rawfeed
  # GitHub-style alerts in Markdown:
  #
  #   > [!NOTE]
  #   > Useful information.
  #
  # Kramdown renders them as a plain blockquote that starts with "[!NOTE]". After the conversion,
  # this turns such a blockquote into an alert box. It is opt-in: `content.github_alerts: true` in
  # _data/generic.yml. A blockquote that does not start with a known marker is not touched.
  module GithubAlerts
    TYPES = {
      "NOTE" => ["note", "info", "Note"],
      "TIP" => ["tip", "success", "Tip"],
      "IMPORTANT" => ["important", "primary", "Important"],
      "WARNING" => ["warning", "warning", "Warning"],
      "CAUTION" => ["caution", "danger", "Caution"]
    }.freeze
    PATTERN = %r{<blockquote>\s*<p>\[!(#{TYPES.keys.join('|')})\][ \t]*(?:<br\s*/?>)?\s*(.*?)</blockquote>}m.freeze

    def self.enabled?(site)
      content = site.data.dig("generic", "content")
      content.is_a?(Hash) && content["github_alerts"] == true
    end

    # Titles come from blog.yml (blog.alerts), in the language of the page.
    def self.titles(site, lang)
      screen = site.config.dig("rawfeed_i18n", "screen", lang) if lang
      blog = screen ? screen.dig("blog", "blog") : site.data.dig("screen", "blog", "blog")
      blog.is_a?(Hash) && blog["alerts"].is_a?(Hash) ? blog["alerts"] : {}
    end

    def self.convert(html, titles = {})
      html.gsub(PATTERN) do
        type = Regexp.last_match(1)
        rest = Regexp.last_match(2)
        slug, bootstrap, default_title = TYPES.fetch(type)
        title = titles[slug].to_s.empty? ? default_title : titles[slug].to_s
        # What follows the marker: the rest of the first paragraph, then the other blocks.
        first, others = rest.split("</p>", 2)
        body = first.to_s.strip.empty? ? "" : "<p>#{first.strip}</p>"
        body += others.to_s.strip
        %(<div class="alert alert-#{bootstrap} markdown-alert markdown-alert-#{slug}" role="note">) +
          %(<p class="markdown-alert-title">#{CGI.escapeHTML(title)}</p>#{body}</div>)
      end
    end
  end
end

Jekyll::Hooks.register %i[pages documents], :post_convert do |doc|
  next unless Rawfeed::GithubAlerts.enabled?(doc.site)
  next unless doc.content.include?("<blockquote>")

  titles = Rawfeed::GithubAlerts.titles(doc.site, doc.data["lang_code"])
  doc.content = Rawfeed::GithubAlerts.convert(doc.content, titles)
end
