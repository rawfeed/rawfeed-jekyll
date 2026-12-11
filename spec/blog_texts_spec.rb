# frozen_string_literal: true

require "spec_helper"
require "json"
require_relative "support/theme_site"

RSpec.describe "Blog texts from blog.yml" do
  let(:post) do
    "---\nlayout: blog/post\ntitle: T\ndate: 2025-01-02 10:00:00 +0000\ntags: [one]\n---\nBody\n"
  end

  it "uses the English defaults" do
    ThemeSite.build(config: "timezone: UTC", posts: { "2025-01-02-a.md" => post }) do |site|
      html = site.read("blog/a/index.html")
      expect(html).to include("end of post")
      expect(site.read("blog/tags/index.html")).to include("[&nbsp;tags&nbsp;]")
    end
  end

  it "takes the texts from blog.yml" do
    yaml = File.read(File.join(ThemeSite::ROOT, "_data/screen/blog.yml"))
    yaml = yaml.sub('end_of_post: "end of post"', 'end_of_post: "fim do post"')
               .sub('tags_label: "tags"', 'tags_label: "etiquetas"')
               .sub(/^  tags:\n    title: "tags"/, "  tags:\n    title: \"etiquetas\"")
               .sub('draft_badge: "this is a draft"', 'draft_badge: "rascunho"')
    ThemeSite.build(config: "timezone: UTC", posts: { "2025-01-02-a.md" => post },
                    data: { "screen/blog.yml" => yaml }) do |site|
      html = site.read("blog/a/index.html")
      expect(html).to include("fim do post")
      expect(html).to include("etiquetas")
      expect(html).not_to include("end of post")
      expect(site.read("blog/tags/index.html")).to include("[&nbsp;etiquetas&nbsp;]")
    end
  end

  it "applies the texts of _data/screen/<lang>/blog.yml in that language only" do
    generic = File.read(File.join(ThemeSite::ROOT, "_data/generic.yml"))
    ThemeSite.build(
      config: "timezone: UTC",
      posts: { "2025-01-02-a.md" => post, "pt-br/2025-01-02-a.md" => post },
      data: { "generic.yml" => generic.sub(%(    default: "en-US"), %(    default: "en-US"\n    available: ["en-US", "pt-BR"])),
              "screen/pt-br/blog.yml" => "blog:\n  post:\n    end_of_post: \"fim do post\"\n" }
    ) do |site|
      expect(site.read("pt-br/blog/a/index.html")).to include("fim do post")
      expect(site.read("blog/a/index.html")).to include("end of post")
    end
  end
end
