# frozen_string_literal: true

require "uri"

module Rawfeed
  module Video
    FILE = /\.(mp4|m4v|webm|ogv|ogg|mov)\z/i

    def rawfeed_video(value, frame_hosts = [])
      href = value.to_s.strip
      return video_result("link", "") if href.empty?
      if href.start_with?("/") && !href.start_with?("//")
        return video_result(FILE.match?(href.split(/[?#]/).first) ? "file" : "link", href)
      end

      href = "https:#{href}" if href.start_with?("//")
      href = "https://#{href}" unless href.match?(/\A[a-z][a-z0-9+.-]*:/i)
      uri = URI.parse(href)
      return video_result("link", "") unless uri.is_a?(URI::HTTP) && uri.host
      return video_result("file", href) if FILE.match?(uri.path)

      src = video_embed(uri)
      return video_result("iframe", href, src) if src
      return video_result("iframe", href) if Array(frame_hosts).include?(uri.origin)

      video_result("link", href)
    rescue URI::InvalidURIError, ArgumentError
      video_result("link", "")
    end

    private

    def video_result(kind, href, src = href)
      { "kind" => kind, "href" => href, "src" => src }
    end

    def video_embed(uri)
      params = URI.decode_www_form(uri.query.to_s).to_h
      first, second = uri.path.split("/").reject(&:empty?)
      case uri.host.downcase
      when /\A(?:youtu\.be|(?:(?:www|m|music)\.)?youtube\.com|(?:www\.)?youtube-nocookie\.com)\z/
        base = "https://www.youtube-nocookie.com/embed/"
        return base + uri.path.delete_prefix("/embed/") + (uri.query ? "?#{uri.query}" : "") if first == "embed"

        id = if uri.host == "youtu.be"
               first
             elsif first == "watch"
               params["v"]
             elsif %w[shorts live v].include?(first)
               second
             end
        return if !id && !params["list"]

        values = params.slice("list")
        time = (params["t"] || params["start"]).to_s.match(/\A(?:(\d+)h)?(?:(\d+)m)?(?:(\d+)s?)?\z/)
        seconds = time && time[1].to_i * 3600 + time[2].to_i * 60 + time[3].to_i
        values["start"] = seconds if seconds && seconds.positive?
        base + URI.encode_www_form_component(id || "videoseries") + (values.empty? ? "" : "?#{URI.encode_www_form(values)}")
      when "player.vimeo.com"
        uri.to_s
      when "vimeo.com", "www.vimeo.com"
        match = uri.path.match(%r{/(\d+)(?:/([a-z0-9]+))?/?\z}i)
        return unless match

        key = match[2] || params["h"]
        "https://player.vimeo.com/video/#{match[1]}" + (key ? "?#{URI.encode_www_form(h: key)}" : "")
      when "dai.ly", "dailymotion.com", "www.dailymotion.com"
        id = uri.host == "dai.ly" ? first : uri.path[%r{\A/(?:embed/)?video/([a-z0-9]+)}i, 1]
        "https://www.dailymotion.com/embed/video/#{id}" if id&.match?(/\A[a-z0-9]+\z/i)
      end
    end
  end
end

Liquid::Template.register_filter(Rawfeed::Video)
