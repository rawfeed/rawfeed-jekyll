require "jekyll"
require "cgi"
require 'digest'
require 'base64'

# Usage: {{ content | wrap_with_class: 'your-class' }}

module Rawfeed
  module AddClassHtml
    def with_class(input, class_name)
      return input if input.to_s.strip.empty?
      # The class name is escaped; the input is HTML content and is kept as it is.
      html_output = "<span class=\"#{CGI.escapeHTML(class_name.to_s)}\">#{input.to_s}</span>"
      return html_output
    end

    alias_method :add_class_html, :with_class

  end
end

Liquid::Template.register_filter(Rawfeed::AddClassHtml)
