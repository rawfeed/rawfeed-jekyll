# frozen_string_literal: true

require "jekyll"

module Rawfeed
  # The archive and categories pages (layout blog/archive) belong to the blog. When the blog is off
  # (`npm run blog:disable` leaves blog/index.md unpublished, so no page with layout blog/index is
  # read), they are not built and not listed in the menu, whatever their own `published` says.
  module BlogPages
    ARCHIVE_LAYOUT = "blog/archive"
    BLOG_LAYOUT = "blog/index"

    def self.blog_enabled?(site)
      site.pages.any? { |page| page.data["layout"] == BLOG_LAYOUT }
    end

    def self.prune(site)
      return if blog_enabled?(site)

      site.pages.reject! { |page| page.data["layout"] == ARCHIVE_LAYOUT }
    end
  end
end

Jekyll::Hooks.register :site, :post_read do |site|
  Rawfeed::BlogPages.prune(site)
end
