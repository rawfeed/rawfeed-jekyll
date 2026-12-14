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

module Rawfeed
  class CategoryPages < Jekyll::Generator
    safe true
    priority :lowest

    def generate(site)
      return unless BlogPages.blog_enabled?(site)

      site.pages.select { |page| page.data["layout"] == BlogPages::ARCHIVE_LAYOUT && page.data["archive_by"] == "category" }.each do |index|
        lang = index.data["lang_code"]
        prefix = index.url.delete_suffix("/")
        site.categories.sort.each do |name, posts|
          next if Array(site.config.dig("rawfeed_i18n", "langs")).any? { |item| item["code"] == name }

          own = lang ? posts.select { |post| post.data["lang_code"] == lang } : posts
          next if own.empty?

          route = "#{prefix}/#{Jekyll::Utils.slugify(name)}/"
          next if site.pages.any? { |page| page.url == route }

          page = Jekyll::PageWithoutAFile.new(site, site.source, route.delete_prefix("/"), "index.html")
          page.data.merge!(index.data.slice("lang", "lang_code", "lang_og", "datelang_key", "locale"))
          page.data.merge!("layout" => "blog/posts_by_tag", "title" => name, "posts" => own,
                           "permalink" => route, "rawfeed_category" => true)
          site.pages << page
        end
      end
    end
  end
end
