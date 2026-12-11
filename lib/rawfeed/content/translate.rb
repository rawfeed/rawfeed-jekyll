# frozen_string_literal: true

require "colorize"
require "date"
require "digest"
require "fileutils"
require "json"
require "yaml"
require_relative "../core/utils"
require_relative "../core/language"
require_relative "../ai/agents"

module Rawfeed
  # Translates the files of the default language (at the root) into the other languages, one file per
  # call to an AI CLI installed on the machine (Claude Code, Codex or OpenCode). rawfeed finds what is
  # missing, builds the request and writes the result; the AI only translates text.
  #
  #   rawfeed blog:translate   -a claude     posts
  #   rawfeed page:translate   -a codex      pages (never the index.md at the root)
  #   rawfeed config:translate -a opencode   interface texts in _data/screen
  #   rawfeed pixel:translate  -a claude     pixels
  #   rawfeed translate        -a claude     all of them
  class Translate
    SKILL = File.join(__dir__, "..", "ai", "skills", "rawfeed-translate", "SKILL.md")
    KINDS = %w[posts pages pixels data].freeze
    # The command of each kind, as shown in the messages.
    COMMANDS = { "posts" => "blog:translate", "pages" => "page:translate", "data" => "config:translate",
                 "pixels" => "pixel:translate" }.freeze
    FRONT_MATTER = /\A---[ \t]*\r?\n(.*?)\r?\n---[ \t]*(?:\r?\n|\z)(.*)\z/m
    DATED = /\A(\d{4}-\d{2}-\d{2})-(.+)\z/
    STAMP_KEY = "rawfeed_source"
    STAMP_LINE = /\A# rawfeed_source: \S+\r?\n/
    OPEN_MARK = "<<<RAWFEED_TRANSLATION"
    CLOSE_MARK = "RAWFEED_TRANSLATION>>>"
    # Pages whose address is part of the theme and is never translated.
    FIXED_PERMALINKS = %w[/ /blog/ /blog/tags/ /pixels/].freeze
    # Data files that only configure the site (CSP, captcha): nothing in them is read by a visitor.
    CONFIG_FILES = %w[head.yml].freeze
    # Keys of data files whose values configure something and must stay as they are.
    FIXED_KEYS = %w[provider mapping type action theme theme_light theme_dark lang shortname repo repo_id
                    repo_category category_id user hostname name address logo qrcode].freeze
    # Values of a data file that are never translated: URLs, paths, colors, e-mails and file names.
    # A leading slash alone is not enough: "/home" is a menu label, "/assets/a.png" and "/contact/" are paths.
    TECHNICAL = %r{\A(?:[a-z][\w+.-]*://|/\S*[/.]|\#|mailto:|tel:)|\A[\w.+-]+@[\w-]+\.[\w.]+\z|\A\S+\.(?:png|jpe?g|gif|svg|webp|ico|pdf|js|css|json|xml)\z}i

    VALUE_OPTIONS = {
      agent: %w[-a --agent --with], lang: %w[-l --lang], ignore: %w[-i --ignore], model: %w[-m --model],
      effort: %w[-e --effort]
    }.freeze
    FLAG_OPTIONS = { update: %w[-u --update], dry_run: %w[-n --dry-run], yes: %w[-y --yes] }.freeze

    Task = Struct.new(:kind, :lang, :source, :target, :status, keyword_init: true)

    class Invalid < StandardError; end

    Agents = Rawfeed::AI::Agents

    def self.run(args, kinds: KINDS)
      new(args, kinds: kinds).run
    end

    # `rawfeed -a <agent> -lm` and `rawfeed ai:models -a <agent>`: the models that --model accepts.
    def self.list_models(args)
      options = Rawfeed::Utils.parse_options(args, values: { agent: %w[-a --agent --with] },
                                                   flags: { list: %w[-lm --list-models] })
      name = check_agent(options[:agent])
      models = Agents.models(name)
      if models.nil?
        puts "[x] Could not read the models of #{Agents::TITLES[name]}. Is it logged in? Try: #{Agents::LOGIN[name]}".red
        exit 1
      end

      default = Agents.default_model(name)
      puts "\nModels of #{Agents::TITLES[name]} (use with -m):".bold
      models.each do |model|
        mark = model[:id] == default ? "*".green : " "
        note = model[:note] ? "  #{model[:note]}" : ""
        puts "  #{mark} #{model[:id]}#{note}"
      end
      puts "\n  * default when -m is not given"
      puts "  Full model names are accepted too (e.g. claude-haiku-5-5)." if name == "claude"
      puts "  -e/--effort is not used with OpenCode." if name == "opencode"
    end

    # `rawfeed ai:status`: which agents are installed and logged in, and their default model.
    def self.status
      puts "\nAI agents for translation:".bold
      Agents::NAMES.each do |name|
        title = Agents::TITLES[name].ljust(12)
        unless Agents.available?(name)
          puts "  #{'x'.red} #{title} not installed - #{Agents::INSTALL[name]}"
          next
        end

        model = Agents.default_model(name)
        login = Agents.logged_in?(name, model)
        state = { true => "logged in".green, false => "not logged in - run: #{Agents::LOGIN[name]}".red,
                  nil => "login unknown".yellow }[login]
        effort = name == "opencode" ? "" : " / #{Agents::DEFAULT_EFFORT}"
        puts "  #{'+'.green} #{title} #{state}  (default: #{model || 'none, use -m'}#{effort})"
      end
    end

    def self.check_agent(value)
      name = value.to_s.strip.downcase
      names = Agents::NAMES.join("|")
      fail!("Choose the AI agent with -a #{names}") if name.empty?
      fail!("Unknown AI agent #{value.inspect}. Use: #{Agents::NAMES.join(', ')}") unless Agents::NAMES.include?(name)
      fail!("#{Agents::TITLES[name]} (#{name}) is not installed or not on the PATH. See #{Agents::INSTALL[name]}") unless Agents.available?(name)

      name
    end

    def self.fail!(message, status = 1)
      puts "[x] #{message}".red
      exit status
    end

    def initialize(args, kinds: KINDS)
      @kinds = kinds
      values = VALUE_OPTIONS
      flags = FLAG_OPTIONS
      if kinds == KINDS # `translate`, every kind
        values = values.merge(only: %w[--only])
        flags = flags.merge(install_skill: %w[--install-skill])
      end
      @options = Rawfeed::Utils.parse_options(args, values: values, flags: flags)
      @update = @options[:update]
      @dry_run = @options[:dry_run]
      @yes = @options[:yes]
      @install_skill = @options[:install_skill]
    end

    def run
      return install_skill if @install_skill

      default, *others = Rawfeed::Utils.languages
      @default = Rawfeed::I18n::Language.new(default)
      if others.empty?
        fail!("There is no language to translate into: layout.language.available in _data/generic.yml " \
              "has no language besides #{@default.code}. Add one with: rawfeed lang:add <code>")
      end
      @targets = target_languages(others)
      @kinds = selected_kinds
      @ignore = ignore_patterns
      select_agent if @options[:agent] || !@dry_run

      tasks = discover
      warn_unused_ignores(tasks)
      report(tasks)
      todo = tasks.select { |task| translate?(task) }
      if todo.empty?
        puts "\n[*] Nothing to translate.".green
        return
      end
      return puts("\n[!] Dry run: nothing was changed.".yellow) if @dry_run

      check_login
      unless @yes
        answer = Rawfeed::Utils.confirm("\nTranslate #{todo.size} file(s) with #{agent_label}?")
        return puts("[!] Canceled.".yellow) if answer == "n"
      end
      translate_all(todo)
    end

    # ---- options --------------------------------------------------------------------------

    def target_languages(others)
      return others.map { |code| Rawfeed::I18n::Language.new(code) } unless @options[:lang]

      code = Rawfeed::I18n::Language.normalize(@options[:lang])
      fail!("#{@options[:lang]} is the default language; its files are the source.") if code == @default.code
      fail!("Unknown language #{@options[:lang].inspect}. Available: #{others.join(', ')}") unless others.include?(code)
      [Rawfeed::I18n::Language.new(code)]
    end

    def selected_kinds
      return @kinds unless @options[:only]

      kinds = @options[:only].split(",").map(&:strip).map { |kind| kind == "post" ? "posts" : kind }
      kinds = kinds.map { |kind| kind.end_with?("s") || kind == "data" ? kind : "#{kind}s" }
      wrong = kinds - KINDS
      fail!("--only accepts: #{KINDS.join(', ')}") if wrong.any?
      kinds
    end

    # -i a.md,_posts/2024-*: a path, a file name or a glob.
    def ignore_patterns
      @options[:ignore].to_s.split(",").map(&:strip).reject(&:empty?).map { |pattern| pattern.sub(%r{\A\./}, "") }
    end

    def ignored?(source)
      @ignore.any? { |pattern| ignore_match?(pattern, source) }
    end

    def ignore_match?(pattern, source)
      source == pattern || File.basename(source) == pattern ||
        File.fnmatch?(pattern, source, File::FNM_PATHNAME | File::FNM_EXTGLOB) ||
        File.fnmatch?(pattern, File.basename(source), File::FNM_EXTGLOB)
    end

    def warn_unused_ignores(tasks)
      @ignore.each do |pattern|
        next if tasks.any? { |task| ignore_match?(pattern, task.source) }

        puts "[!] --ignore #{pattern}: no file matches it".yellow
      end
    end

    def select_agent
      @agent = self.class.check_agent(@options[:agent])
      @model = @options[:model] || Agents.default_model(@agent)
      fail!("OpenCode has no free model available. Choose one with -m (see: rawfeed -a opencode -lm)") if @model.nil?
      check_model if @options[:model]

      # OpenCode: --effort is ignored, as many of its models have no reasoning levels.
      return if @agent == "opencode"

      @effort = (@options[:effort] || Agents::DEFAULT_EFFORT).downcase
      fail!("--effort accepts: #{Agents::EFFORTS.join(', ')}") unless Agents::EFFORTS.include?(@effort)
    end

    # Codex and OpenCode list their models; Claude Code accepts aliases and full names.
    def check_model
      return if @agent == "claude"

      models = Agents.models(@agent)
      return if models.nil? || models.any? { |model| model[:id] == @model }

      puts "[!] #{@model} is not in the list of #{Agents::TITLES[@agent]} models (see: rawfeed -a #{@agent} -lm). Trying it anyway.".yellow
    end

    def check_login
      return unless Agents.logged_in?(@agent, @model) == false

      fail!("#{Agents::TITLES[@agent]} is not logged in. Log in with: #{Agents::LOGIN[@agent]}")
    end

    def agent_label
      parts = [@agent, @model]
      parts << "effort #{@effort}" if @effort
      parts.join(" / ")
    end

    # ---- discovery ------------------------------------------------------------------------

    def discover
      @targets.flat_map do |lang|
        @kinds.flat_map do |kind|
          sources(kind).map { |source| task_for(kind, lang, source) }
        end
      end
    end

    def sources(kind)
      case kind
      when "posts" then dated(Dir.glob(File.join("_posts", "*.{md,markdown}")))
      when "pixels" then dated(Dir.glob(File.join("_pixels", "*.{md,markdown}")))
      when "pages"
        # The index.md at the root is never translated. The blog, tags and pixels pages are, into
        # _pages/<code>/blog/index.md and so on.
        Dir.glob(File.join("_pages", "*.{md,markdown}")).sort +
          Rawfeed::I18n::SECTION_PAGES.select { |rel| File.file?(rel) }
      when "data" then Dir.glob(File.join("_data", "screen", "*.yml")).sort.select do |file|
          !CONFIG_FILES.include?(File.basename(file)) && prose_in_file?(file)
        end
      end
    end

    def dated(files)
      files.sort.select { |file| File.basename(file).match?(DATED) }
    end

    def target_dir(kind, lang)
      case kind
      when "posts" then File.join("_posts", lang.code)
      when "pixels" then File.join("_pixels", lang.code)
      when "pages" then File.join("_pages", lang.code)
      when "data" then File.join("_data", "screen", lang.code)
      end
    end

    def task_for(kind, lang, source)
      return Task.new(kind: kind, lang: lang, source: source, status: :ignored) if ignored?(source)

      target = kind == "data" ? data_target(kind, lang, source) : doc_target(kind, lang, source)
      Task.new(kind: kind, lang: lang, source: source, target: target, status: status(kind, source, target))
    end

    def data_target(kind, lang, source)
      path = File.join(target_dir(kind, lang), File.basename(source))
      File.file?(path) ? path : nil
    end

    # The translation of a post, pixel or page: same `ref`, or (pages) the same permalink.
    def doc_target(kind, lang, source)
      src = front_matter_data(File.read(source, encoding: "UTF-8"))
      ref = src["ref"].to_s
      permalink = src["permalink"].to_s
      candidates(kind, lang).each do |path, data|
        return path if !ref.empty? && data["ref"].to_s == ref
        return path if kind == "pages" && !permalink.empty? && data["permalink"].to_s == permalink
      end
      nil
    end

    def candidates(kind, lang)
      @candidates ||= {}
      @candidates[[kind, lang.code]] ||= Dir.glob(File.join(target_dir(kind, lang), "**", "*.{md,markdown,html}")).sort.map do |path|
        [path, front_matter_data(File.read(path, encoding: "UTF-8"))]
      end
    end

    # :missing, :copy (identical to the source), :outdated, :current, :manual (translated by hand).
    def status(kind, source, target)
      return :missing unless target

      src = File.read(source, encoding: "UTF-8")
      dst = File.read(target, encoding: "UTF-8")
      stamp = kind == "data" ? dst[/\A# rawfeed_source: (\S+)/, 1] : front_matter_data(dst)[STAMP_KEY]
      return stamp.to_s == source_hash(kind, src) ? :current : :outdated if stamp

      same = if kind == "data"
               dst.sub(STAMP_LINE, "").strip == src.strip
             else
               split(dst)&.last.to_s.strip == split(src)&.last.to_s.strip
             end
      same ? :copy : :manual
    end

    def translate?(task)
      %i[missing copy].include?(task.status) || (task.status == :outdated && @update)
    end

    def report(tasks)
      labels = { missing: "missing", copy: "untranslated copy", outdated: "outdated", current: "up to date",
                 manual: "translated by hand, kept", ignored: "ignored (--ignore)" }
      puts "\nTranslations from #{@default.code} (#{@agent ? agent_label : 'dry run'}):".bold
      tasks.group_by(&:lang).each do |lang, list|
        puts "\n  #{lang.code} - #{lang.label}".cyan
        list.each do |task|
          next if task.status == :current

          note = labels[task.status]
          note += " (use --update)" if task.status == :outdated && !@update
          mark = translate?(task) ? "+".green : "-".yellow
          puts "    #{mark} #{task.source.ljust(52)} #{note}"
        end
        current = list.count { |task| task.status == :current }
        puts "    #{current} file(s) up to date" if current.positive?
      end
    end

    # ---- translation ----------------------------------------------------------------------

    def translate_all(todo)
      instructions = skill_body
      done = 0
      failed = []
      todo.each_with_index do |task, index|
        print "[#{index + 1}/#{todo.size}] #{task.lang.code} #{task.source} ... "
        begin
          path = translate_one(task, instructions)
          done += 1
          puts "ok -> #{path}".green
        rescue Agents::Error => e
          puts "failed".red
          stop!(e, done, todo.size - index) if %i[quota auth].include?(e.kind)
          failed << task
          puts "    #{e.message}".red
        rescue Invalid => e
          failed << task
          puts "skipped: #{e.message}".red
        end
      end
      puts "\n[*] #{done} file(s) translated.".green
      return if failed.empty?

      puts "[!] #{failed.size} file(s) were not translated. Run the command again to retry them.".yellow
      exit 1
    rescue Interrupt
      puts "\n[!] Stopped by the user.".yellow
      exit 130
    end

    # A spent quota or a lost login would make every other file fail too: stop here.
    def stop!(error, done, left)
      title = Agents::TITLES[@agent]
      puts "\n[*] #{done} file(s) translated before stopping.".green if done.positive?
      puts "[!] #{left} file(s) left untranslated. Run the command again later to continue.".yellow
      if error.kind == :quota
        fail!("#{title} usage limit reached (quota exhausted or rate limited). Wait for it to reset, or use " \
              "another model (-m) or agent (-a).\n    #{error.message}", 2)
      end
      fail!("#{title} is not logged in or the session expired. Log in with: #{Agents::LOGIN[@agent]}\n    #{error.message}")
    end

    def translate_one(task, instructions)
      ensure_ref(task) unless task.kind == "data" || section_page?(task)
      source_text = File.read(task.source, encoding: "UTF-8")
      answer = Rawfeed::AI::Agents.call(@agent, instructions: instructions,
                                                message: request(task, source_text), model: @model, effort: @effort)
      output = extract(answer)
      raise Invalid, "the answer had no translated file" if output.nil?

      task.kind == "data" ? write_data(task, source_text, output) : write_doc(task, source_text, output)
    end

    def skill_body
      text = File.read(SKILL, encoding: "UTF-8")
      split(text)&.last || text
    end

    def request(task, source_text)
      kind = { "posts" => "blog post", "pixels" => "photo post (pixel)", "pages" => "page",
               "data" => "YAML data file with interface texts" }[task.kind]
      lines = [
        "Translate this rawfeed #{kind} from #{@default.label} (#{@default.code}) into #{task.lang.label} (#{task.lang.code}).",
        "Source file: #{task.source}"
      ]
      tags = existing_tags(task)
      lines << "Tags already used in #{task.lang.code}: #{tags.join(', ')}" if tags.any?
      if task.kind == "data"
        fixed = fixed_values(load_yaml(source_text))
        lines << "Keep these configuration values exactly as they are: #{fixed.join('; ')}" if fixed.any?
      elsif fixed_permalink?(source_text)
        lines << "Keep `permalink: #{front_matter_data(source_text)['permalink']}` unchanged."
      end
      lines << ""
      lines << "Source file between the SOURCE markers:"
      lines << "<<<SOURCE"
      lines << source_text.chomp
      lines << "SOURCE>>>"
      lines.join("\n")
    end

    def existing_tags(task)
      return [] unless %w[posts pixels].include?(task.kind)

      candidates(task.kind, task.lang).flat_map { |_, data| Array(data["tags"]).map(&:to_s) }.uniq.sort.first(80)
    end

    # The source keeps a `ref`, the link between the translations of a post or page.
    def ensure_ref(task)
      text = File.read(task.source, encoding: "UTF-8")
      fm, body = split(text)
      raise Invalid, "#{task.source} has no front matter" unless fm
      return unless front_matter_data(text)["ref"].to_s.empty?

      File.write(task.source, "---\n#{set_key(fm, 'ref', source_slug(task))}\n---\n#{body}")
    end

    def source_slug(task)
      base = File.basename(task.source, ".*")
      return "home" if base == "index"

      base[DATED, 2] || base
    end

    # The translated file, between the markers. Tolerates a code fence around it.
    def extract(answer)
      text = answer.to_s
      if (start = text.index(OPEN_MARK)) && (finish = text.index(CLOSE_MARK, start))
        text = text[(start + OPEN_MARK.length)...finish]
      end
      text = text.sub(/\A[^\n]*\n/, "") if text.start_with?(OPEN_MARK)
      text = text.strip
      # A fence around the whole answer (never the start of a post, a page or a YAML file).
      text = text.sub(/\A```[\w-]*\n/, "").sub(/\n```\z/, "") if text.start_with?("```")
      text = "#{text.strip}\n"
      text.strip.empty? ? nil : text
    end

    # ---- documents ------------------------------------------------------------------------

    def write_doc(task, source_text, output)
      src_fm, src_body = split(source_text)
      out_fm, out_body = split(output)
      raise Invalid, "the answer has no front matter" unless out_fm

      src = front_matter_data(source_text, strict: true)
      out = front_matter_data(output, strict: true)
      check_doc(src, src_body, out, out_body, source_text, output)

      fm = src["ref"].to_s.empty? ? out_fm : set_key(out_fm, "ref", src["ref"])
      fm = set_key(fm, STAMP_KEY, source_hash(task.kind, source_text))
      permalink = translated_permalink(src, out) if task.kind == "pages"
      fm = set_key(fm, "permalink", permalink) if permalink
      text = "---\n#{fm}\n---\n#{out_body}"

      path = doc_path(task, out, permalink)
      FileUtils.mkdir_p(File.dirname(path))
      File.write(path, text)
      File.delete(task.target) if task.target && File.expand_path(task.target) != File.expand_path(path)
      path
    end

    def check_doc(src, src_body, out, out_body, source_text, output)
      raise Invalid, "the translated title is empty" if src["title"] && out["title"].to_s.strip.empty?

      %w[layout date].each do |key|
        next unless src.key?(key)
        raise Invalid, "the answer changed `#{key}`" unless out[key].to_s == src[key].to_s
      end
      fences = ->(text) { text.to_s.scan(/^\s*(?:```|~~~)/).size }
      raise Invalid, "the number of code blocks changed" unless fences.call(out_body) == fences.call(src_body)

      liquid = ->(text) { text.scan(/\{%|\{\{/).size }
      raise Invalid, "the number of Liquid tags changed" unless liquid.call(output) == liquid.call(source_text)
    end

    def fixed_permalink?(source_text)
      permalink = front_matter_data(source_text)["permalink"].to_s
      permalink.empty? || FIXED_PERMALINKS.include?(permalink)
    end

    # The address in the target language, without accents. Theme addresses do not change.
    def translated_permalink(src, out)
      original = src["permalink"].to_s
      return original if original.empty? || FIXED_PERMALINKS.include?(original)

      src_parts = original.split("/").reject(&:empty?)
      out_parts = out["permalink"].to_s.split("/").reject(&:empty?)
      out_parts = src_parts if out_parts.size != src_parts.size

      parts = out_parts.each_with_index.map do |part, index|
        slug = Rawfeed::Utils.slug_generator(part.to_s)
        slug.empty? ? src_parts[index] : slug
      end
      "/#{parts.join('/')}#{original.end_with?('/') ? '/' : ''}"
    end

    # The blog, tags and pixels pages at the root (blog/index.md). They keep their address and are
    # linked to their translation by it, so no `ref` is added to them.
    def section_page?(task)
      task.kind == "pages" && Rawfeed::I18n::SECTION_PAGES.include?(task.source)
    end

    def doc_path(task, out, permalink)
      dir = target_dir(task.kind, task.lang)
      return File.join(dir, task.source) if section_page?(task) # _pages/<code>/blog/index.md
      ext = File.extname(task.source)
      base = File.basename(task.source, ext)
      name = case task.kind
             when "pages"
               last = permalink.to_s.split("/").reject(&:empty?).last
               base == "index" || last.nil? ? base : last
             else
               date, slug = base.match(DATED).captures
               title = Rawfeed::Utils.slug_generator(out["title"].to_s)
               "#{date}-#{title.empty? ? slug : title}"
             end
      unique_path(File.join(dir, "#{name}#{ext}"), task.target)
    end

    def unique_path(path, current)
      return path if !File.exist?(path) || (current && File.expand_path(current) == File.expand_path(path))

      ext = File.extname(path)
      stem = path.delete_suffix(ext)
      (2..).each do |n|
        candidate = "#{stem}-#{n}#{ext}"
        return candidate unless File.exist?(candidate)
      end
    end

    # ---- data files -----------------------------------------------------------------------

    def write_data(task, source_text, output)
      output = output.sub(STAMP_LINE, "")
      src = load_yaml(source_text)
      out = begin
        load_yaml(output)
      rescue Psych::Exception => e
        raise Invalid, "the answer is not valid YAML (#{e.message.lines.first.strip})"
      end
      raise Invalid, "the answer changed the keys of the file" unless same_shape?(src, out)
      changed = fixed_difference(src, out)
      raise Invalid, "the answer changed the fixed value #{changed}" if changed

      path = File.join(target_dir(task.kind, task.lang), File.basename(task.source))
      FileUtils.mkdir_p(File.dirname(path))
      File.write(path, "# rawfeed_source: #{source_hash(task.kind, source_text)}\n#{output}")
      path
    end

    # The first URL, path, number or configuration value that the answer changed, as "path.to.key".
    def fixed_difference(source, output, path = [], key = nil)
      case source
      when Hash
        source.each do |name, value|
          found = fixed_difference(value, output[name], path + [name], name.to_s)
          return found if found
        end
        nil
      when Array
        source.each_with_index do |value, i|
          found = fixed_difference(value, output[i], path + [i], key)
          return found if found
        end
        nil
      else
        return nil if (prose?(source) && !FIXED_KEYS.include?(key)) || source == output

        "#{path.join('.')} (#{source.inspect} -> #{output.inspect})"
      end
    end

    # "path.to.key: value" of the configuration values, sent to the AI so it keeps them.
    def fixed_values(value, path = [], key = nil, out = [])
      case value
      when Hash then value.each { |name, item| fixed_values(item, path + [name], name.to_s, out) }
      when Array then value.each_with_index { |item, i| fixed_values(item, path + [i], key, out) }
      else out << "#{path.join('.')}: #{value.inspect}" if prose?(value) && FIXED_KEYS.include?(key)
      end
      out
    end

    # Text a visitor reads, as opposed to a URL, a path, a color, a number or a boolean.
    def prose?(value)
      value.is_a?(String) && value.match?(/\p{L}/) && !value.strip.match?(TECHNICAL)
    end

    def prose_in?(value)
      case value
      when Hash then value.values.any? { |item| prose_in?(item) }
      when Array then value.any? { |item| prose_in?(item) }
      else prose?(value)
      end
    end

    def prose_in_file?(file)
      prose_in?(load_yaml(File.read(file, encoding: "UTF-8")))
    rescue Psych::Exception
      false
    end

    def same_shape?(source, output)
      case source
      when Hash then output.is_a?(Hash) && source.keys == output.keys && source.all? { |key, value| same_shape?(value, output[key]) }
      when Array then output.is_a?(Array) && source.size == output.size && source.zip(output).all? { |a, b| same_shape?(a, b) }
      else !output.is_a?(Hash) && !output.is_a?(Array)
      end
    end

    # ---- skill ----------------------------------------------------------------------------

    def install_skill
      %w[.claude/skills .agents/skills].each do |root|
        path = File.join(root, "rawfeed-translate", "SKILL.md")
        if File.exist?(path) && File.read(path) == File.read(SKILL)
          puts "[*] #{path} is up to date".green
        else
          FileUtils.mkdir_p(File.dirname(path))
          FileUtils.cp(SKILL, path)
          puts ":: Installed #{path}".green
        end
      end
      puts "[!] .claude/skills is read by Claude Code and OpenCode; .agents/skills by Codex and OpenCode.".yellow
    end

    # ---- helpers --------------------------------------------------------------------------

    def split(text)
      match = text.match(FRONT_MATTER)
      match ? [match[1], match[2]] : nil
    end

    def front_matter_data(text, strict: false)
      fm, = split(text)
      return {} unless fm

      data = load_yaml(fm)
      data.is_a?(Hash) ? data : {}
    rescue Psych::Exception => e
      raise Invalid, "invalid front matter (#{e.message.lines.first.strip})" if strict

      {}
    end

    def load_yaml(text)
      YAML.safe_load(text, permitted_classes: [Date, Time], aliases: true)
    end

    # Replaces (or adds) a one-line top-level key in a front matter block, keeping everything else.
    def set_key(front_matter, key, value)
      line = "#{key}: #{value.to_s.to_json}"
      lines = front_matter.split("\n", -1)
      index = lines.index { |l| l.match?(/\A#{Regexp.escape(key)}:(\s|\z)/) }
      if index
        lines[index] = line
        lines.delete_at(index + 1) while lines[index + 1]&.match?(/\A\s+\S/) # an old multi-line value
      else
        lines << line
      end
      lines.join("\n")
    end

    # Changes in the source make the translation outdated. The `ref` line is ignored.
    def source_hash(kind, text)
      text = text.sub(/^ref:.*\r?\n/, "") unless kind == "data"
      Digest::SHA256.hexdigest(text)[0, 12]
    end

    def fail!(message, status = 1)
      self.class.fail!(message, status)
    end
  end
end
