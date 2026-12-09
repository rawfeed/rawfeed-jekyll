require "jekyll"

module Rawfeed
  module ReadingTimeFilter
    def reading_time(input)
      site = (@context && @context.registers[:site]) || (Jekyll.sites.first rescue nil)
      page = (@context && @context.registers[:page]) || {}
      lang = page["lang_code"]
      i18n_screen = site&.config&.dig("rawfeed_i18n", "screen")
      if i18n_screen && lang && i18n_screen[lang]
        # Several languages: the blog texts of this page's language (_data/screen/<lang>/blog.yml).
        reading = i18n_screen[lang].dig("blog", "blog", "post", "reading_time")
      else
        # Single language: unchanged behaviour (this path ignores the blog.yml values).
        blog_data = site&.data&.dig("screen", "blog") rescue {}
        reading = blog_data&.dig("post", "reading_time")
      end
      words_per_minute = reading&.dig("words_per_minute") || 180
      message = reading&.dig("message") || ["Read this post in", "Read this post in less than"]
      minutes_text = reading&.dig("minutes_label") || ["minute", "minutes"]
      words = input.split.size;
      minutes = ( words / words_per_minute ).floor
      minutes_label = minutes == 1 ? "#{minutes_text[0]}" : "#{minutes_text[1]}"
      minutes > 0 ? "#{message[0]} #{minutes} #{minutes_label}" : "#{message[1]} 1 #{minutes_text[0]}"
    end
  end
end
Liquid::Template.register_filter(Rawfeed::ReadingTimeFilter)
