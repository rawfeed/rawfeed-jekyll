#encoding: utf-8

require 'yaml'
require "colorize"
require "fileutils"

module Rawfeed
  class Layout
    CONFIG_PATH = Rawfeed::CONFIG['CONFIG_YML']
    BACKUP_PATH = "_config.yml.bak"
    # Matches the YAML front matter block at the start of a file (LF or CRLF line endings).
    FRONT_MATTER = /\A(---[ \t]*\r?\n.*?\r?\n---[ \t]*\r?\n?)/m

    def self.home_about(verbose)
      set_front_matter("index.md", "layout", "home")

      if verbose
        puts "Home page changed to 'about' successfully!".green
      end
    end

    def self.home_blog
      set_front_matter("index.md", "layout", "blog/index")

      puts "Home page changed to 'blog' successfully!".green
    end

    def self.change_yml(section, key, new_value, path_match = nil)
      raise "File #{CONFIG_PATH} not found" unless File.exist?(CONFIG_PATH)

      yaml_value = case new_value
                  when true then "true"
                  when false then "false"
                  else
                    s = new_value.to_s
                    s =~ /\A[-+]?\d+(\.\d+)?\z/ ? s : "\"#{s.gsub('"', '\"')}\""
                  end

      lines = File.readlines(CONFIG_PATH)
      modified = false

      # === CASE 1: defaults → scope.path ===
      if section == "defaults"
        # The path must match exactly: "_posts" must not match "_posts_old".
        path_re = /^\s*path:\s*["']?#{Regexp.escape(path_match)}["']?[ \t]*(#.*)?\r?$/
        path_indices = lines.each_index.select { |i| lines[i] =~ path_re }
        path_indices.each do |path_i|
          start_i = (0..path_i).to_a.reverse.find { |j| lines[j] =~ /^\s*-\s*scope:/ }
          next unless start_i

          values_i = ((start_i + 1)..[lines.length - 1, start_i + 40].min)
                      .find { |k| lines[k] =~ /^\s*values:[ \t]*(#.*)?\r?$/ }
          next unless values_i

          dash_indent = lines[start_i][/^\s*/].size
          published_i = nil
          m = values_i + 1
          while m < lines.length
            line = lines[m]
            break if line =~ /^\s*-\s*scope:/ && line[/^\s*/].size == dash_indent
            break if line =~ /^[^\s#]/ && line[/^\s*/].size <= dash_indent
            if line =~ /^\s*#{key}\s*:/
              published_i = m
              break
            end
            m += 1
          end

          if published_i
            indent = lines[published_i][/^\s*/]
            end_comment = lines[published_i][/#.*/] ? " " + lines[published_i][/#.*/].chomp : ""
            lines[published_i] = "#{indent}#{key}: #{yaml_value}#{end_comment}\n"
            modified = true
          else
            values_indent = lines[values_i][/^\s*/]
            insert_indent = values_indent + "  "
            lines.insert(values_i + 1, "#{insert_indent}#{key}: #{yaml_value}\n")
            modified = true
          end
        end

      # === CASE 2: Simple section, e.g. pagination.enabled ===
      else
        section_re = /^#{Regexp.escape(section)}:[ \t]*(#.*)?\r?$/
        section_i = lines.find_index { |l| l =~ section_re }
        if section_i
          indent_section = lines[section_i][/^\s*/]
          key_indent = indent_section + "  "
          key_i = nil
          m = section_i + 1
          while m < lines.length
            line = lines[m]
            # A new top-level key ends the section. Comment lines do not.
            break if line =~ /^[^\s#]/
            if line =~ /^\s*#{key}\s*:/
              key_i = m
              break
            end
            m += 1
          end

          if key_i
            indent = lines[key_i][/^\s*/]
            end_comment = lines[key_i][/#.*/] ? " " + lines[key_i][/#.*/].chomp : ""
            lines[key_i] = "#{indent}#{key}: #{yaml_value}#{end_comment}\n"
            modified = true
          else
            lines.insert(section_i + 1, "#{key_indent}#{key}: #{yaml_value}\n")
            modified = true
          end
        end
      end

      unless modified
        puts "[!] Could not change #{section}.#{key} in #{CONFIG_PATH}: the setting was not found".red
        exit 1
      end

      # The original file is saved once per run, before the first change, so a second
      # change in the same run does not overwrite the backup with a half-edited file.
      @backup_written ||= begin
        FileUtils.cp(CONFIG_PATH, BACKUP_PATH)
        true
      end
      write_atomic(CONFIG_PATH, lines.join)

      { changed: true, backup: BACKUP_PATH, path: CONFIG_PATH }
    end

    def self.blog_index(value)
      each_section_page("blog/index.md") do |file, copy|
        set_front_matter(file, "published", value, optional: copy)
        set_front_matter(file, "enabled", value, indented: true, optional: copy)
      end
    end

    def self.pixels_index(value)
      each_section_page("pixels/index.md") { |file, copy| set_front_matter(file, "published", value, optional: copy) }
    end

    def self.tags_index(value)
      each_section_page("blog/tags/index.md") { |file, copy| set_front_matter(file, "published", value, optional: copy) }
    end

    # The section page at the root and its copies in the language folders (_pages/pt-br/blog/index.md),
    # so turning the blog or the pixels off also hides them in every language.
    def self.each_section_page(rel)
      yield rel, false
      Dir.glob(File.join(Rawfeed::CONFIG['PAGES_DIR'], "*", rel)).sort.each { |file| yield file, true }
    end

    # Replaces the value of `key` inside the front matter of `file`.
    # Only the front matter is edited, so a `layout:` line in the body is left alone.
    # Exits with an error when the key is missing, instead of reporting success.
    # With optional: true (the copies in the language folders) a missing key is only a warning.
    def self.set_front_matter(file, key, value, indented: false, optional: false)
      content = File.read(file, encoding: "UTF-8")
      match = content.match(FRONT_MATTER)
      unless match
        puts "[!] #{file} has no front matter".red
        return if optional

        exit 1
      end

      front = match[1]
      prefix = indented ? "^[ \\t]+" : "^"
      pattern = /(#{prefix}#{Regexp.escape(key)}:)[ \t]*[^\s#]+([ \t]+#.*)?[ \t]*(\r?)$/
      unless front.match?(pattern)
        puts "[!] #{file}: the '#{key}' key was not found in the front matter".red
        return if optional

        exit 1
      end

      new_front = front.sub(pattern) { "#{Regexp.last_match(1)} #{value}#{Regexp.last_match(2)}#{Regexp.last_match(3)}" }
      write_atomic(file, new_front + content[match[1].length..])
    end

    # Writes to a temporary file and renames it, so an interrupted write never leaves a truncated file.
    def self.write_atomic(file, content)
      tmp = "#{file}.tmp-#{Process.pid}"
      File.write(tmp, content, encoding: "UTF-8")
      File.rename(tmp, file)
    ensure
      File.delete(tmp) if tmp && File.exist?(tmp)
    end

  end
end
