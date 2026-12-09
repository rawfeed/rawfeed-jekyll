# frozen_string_literal: true

require "jekyll"
require "fileutils"
require "yaml"
require "json"
require "date"

module Jekyll
  class AuthorGenerator < Generator
    safe true
    priority :low

    def generate(site)
      generic_yml = File.join(site.source, "_data", "generic.yml")

      unless File.exist?(generic_yml)
        Jekyll.logger.error "[AuthorPlugin]", "File _data/generic.yml not found!"
        return
      end

      # safe_load: generic.yml is data, it must not create arbitrary Ruby objects.
      generic_data = YAML.safe_load_file(generic_yml, permitted_classes: [Date, Time]) || {}
      author_value = generic_data["author"]

      unless author_value
        Jekyll.logger.warn "[AuthorPlugin]", "Field 'author' not found in generic.yml."
        return
      end

      targets = [
        "index.md",
        "blog/index.md",
        "blog/tags/index.md",
        "pixels/index.md"
      ]

      targets.each do |relative_path|
        abs_path = File.join(site.source, relative_path)
        next unless File.exist?(abs_path)

        content = File.read(abs_path)
        updated = nil
        # to_json produces a valid double-quoted YAML scalar. Block forms of sub/gsub keep
        # backslashes and \1 in the author name from being read as replacement patterns.
        yaml_author = "author: #{author_value.to_s.to_json}"

        if content =~ /^author:\s*.+$/
          updated = content.gsub(/^author:\s*.+$/) { yaml_author }
        elsif content =~ /\A---\s*\n/
          updated = content.sub(/\A---\s*\n/) { |m| "#{m}#{yaml_author}\n" }
        end

        if updated && updated != content
          File.write(abs_path, updated)
          Jekyll.logger.info "[AuthorPlugin]", "Updated #{relative_path} → author: #{author_value}"
        else
          Jekyll.logger.debug "[AuthorPlugin]", "No changes to #{relative_path}"
        end
      end
    rescue StandardError => e
      Jekyll.logger.error "[AuthorPlugin]", "Error: #{e.message}"
    end
  end
end
