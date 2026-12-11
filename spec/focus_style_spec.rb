# frozen_string_literal: true

require "spec_helper"
require_relative "support/theme_site"

RSpec.describe "Focus indicator" do
  it "shows a keyboard focus ring and never hides it with outline: 0 !important" do
    ThemeSite.build do |site|
      css = site.read("assets/css/style.css")
      expect(css).to include(":focus-visible{outline:2px solid var(--primary-color) !important")
      expect(css).to include(":focus:not(:focus-visible){outline:none}")
      expect(css).not_to match(/outline:\s*(0|none)\s*!important/)
      # --primary-color exists in both themes, so the ring is visible in light and dark.
      expect(css).to match(/:root\[data-theme=light\]\{[^}]*--primary-color:/)
      expect(css).to match(/:root\[data-theme=dark\]\{[^}]*--primary-color:/)
    end
  end
end
