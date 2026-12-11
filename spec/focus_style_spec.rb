# frozen_string_literal: true

require "spec_helper"
require_relative "support/theme_site"

RSpec.describe "Focus indicator" do
  it "shows a keyboard focus ring and never hides it with outline: 0 !important" do
    ThemeSite.build do |site|
      css = site.read("assets/css/style.css")
      expect(css).to include(":focus-visible{outline:2px solid var(--primary-color) !important")
      expect(css).to include(":focus:not(:focus-visible){outline:none}")
      # the only outline:none !important rules are the two inputs below (terminal and search)
      hidden = css.scan(/([^}]*)\{[^}]*outline:\s*(?:0|none)\s*!important[^}]*\}/).flatten
      expect(hidden.join).to match(/\A(\.blog-search__wrap \.blog-search__input:focus(-visible)?,?|\.terminal-screen \.input:focus(-visible)?,?)+\z/)
      # --primary-color exists in both themes, so the ring is visible in light and dark.
      expect(css).to match(/:root\[data-theme=light\]\{[^}]*--primary-color:/)
      expect(css).to match(/:root\[data-theme=dark\]\{[^}]*--primary-color:/)
    end
  end
end

RSpec.describe "Focus ring exceptions" do
  it "draws no outline on the terminal input and the search input" do
    ThemeSite.build do |site|
      css = site.read("assets/css/style.css")
      expect(css).to match(/\.terminal-screen \.input:focus-visible\{[^}]*outline:none !important/)
      expect(css).to match(/\.blog-search__wrap \.blog-search__input:focus-visible\{[^}]*outline:none !important/)
      expect(css).to include(":focus-visible{outline:2px solid var(--primary-color) !important") # other controls keep it
    end
  end
end
