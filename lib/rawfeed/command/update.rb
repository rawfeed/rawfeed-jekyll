# frozen_string_literal: true

require "bundler"
require "fileutils"
require "json"
require "net/http"
require "open3"
require "optparse"
require "psych"
require "rubygems/package"
require "tempfile"
require "tmpdir"
require "zlib"

module Rawfeed
  class Update
    API = "https://api.github.com/repos/rawfeed/rawfeed-jekyll"
    VERSION_FILE = "lib/rawfeed/core/version.rb"
    STABLE = /\A\d+\.\d+\.\d+\z/
    SOURCE_FILES = %w[Gemfile package.json rawfeed.gemspec Rakefile assets/style.scss].freeze
    SOURCE_DIRS = %w[lib exe _includes _layouts _sass assets/css assets/js assets/json
                     assets/fonts assets/icons assets/vendors docs spec].freeze
    GEM_DECLARATION = /^(\s*gem\s+["']rawfeed["']\s*,\s*)(["'])[^"'\r\n]+\2(?=\s*(?:#.*)?$)/

    class Error < StandardError; end

    def self.run(args)
      options = {}
      parser = OptionParser.new do |cli|
        cli.banner = "Usage: npm run update -- [--dry-run] [--base PATH] [--project PATH]"
        cli.on("--dry-run") { options[:dry_run] = true }
        cli.on("--base PATH") { |path| options[:base] = path }
        cli.on("--project PATH") { |path| options[:project] = path }
      end
      parser.parse!(args)
      raise Error, "Unexpected arguments: #{args.join(' ')}" unless args.empty?

      new(**options).run
    rescue Error, SystemCallError, IOError, JSON::ParserError, Psych::Exception,
           OptionParser::ParseError, Bundler::BundlerError, Net::HTTPError, Zlib::Error => e
      warn "Update failed: #{e.message}"
      exit 1
    end

    def initialize(project: Dir.pwd, base: nil, dry_run: false)
      @project = File.realpath(project)
      @base = File.realpath(base) if base
      @dry_run = dry_run
      @checkout = File.file?(File.join(@project, "rawfeed.gemspec"))
    end

    def run
      raise Error, "Missing _config.yml in #{@project}" unless read_local("_config.yml")

      current = installed_version
      release = JSON.parse(fetch("#{API}/releases/latest"))
      target = release.fetch("tag_name", "").delete_prefix("v")
      unless STABLE.match?(target) && release["tag_name"] == "v#{target}" && !release["draft"] && !release["prerelease"]
        raise Error, "GitHub did not return a stable release"
      end
      if Gem::Version.new(target) <= Gem::Version.new(current)
        puts "RAWFeed #{current} is up to date."
        return
      end

      Dir.mktmpdir("rawfeed-update-") do |work|
        @work = work
        @old = @base || download_source(current, "base")
        @new = download_source(target, "release")
        verify_source(@old, current)
        verify_source(@new, target)
        puts "RAWFeed #{current} -> #{target}"
        if @dry_run
          plan(target)
        else
          with_lock do |workspace|
            raise Error, "The installed version changed. Run the update again." if installed_version != current

            changes = plan(target)
            originals = (changes.keys + ["Gemfile.lock"]).to_h { |path| [path, read_local(path)] }
            stage_bundle(changes, target)
            if originals.any? { |path, bytes| read_local(path) != bytes }
              raise Error, "Project files changed while Bundler was running. Run the update again."
            end
            apply(changes, workspace, target)
          end
        end
      end
    end

    private

    def source_version(dir)
      read_source(dir, VERSION_FILE)&.[](/^\s*VERSION = "(\d+\.\d+\.\d+)"\s*$/, 1)
    end

    def verify_source(dir, expected)
      gemspec = read_source(dir, "rawfeed.gemspec")
      unless gemspec&.match?(/^\s*spec\.name\s*=\s*["']rawfeed["']/) &&
             read_source(dir, "_config.yml") && source_version(dir) == expected
        raise Error, "Expected RAWFeed #{expected} in #{dir}"
      end
    end

    def installed_version
      version = if @checkout
                  source_version(@project)
                else
                  lockfile = read_local("Gemfile.lock")
                  raise Error, "Install the current bundle before updating" unless lockfile

                  lockfile[/^    rawfeed \((\d+\.\d+\.\d+)\)$/, 1]
                end
      raise Error, "Cannot identify the installed stable RAWFeed version" unless STABLE.match?(version.to_s)

      version
    end

    def fetch(address, redirects = 4, &body)
      uri = URI(address)
      unless uri.is_a?(URI::HTTPS) && %w[api.github.com codeload.github.com].include?(uri.host) && uri.port == 443
        raise Error, "Unexpected GitHub URL #{address}"
      end
      Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: 15, read_timeout: 30) do |http|
        request = Net::HTTP::Get.new(uri, "User-Agent" => "rawfeed-jekyll-update")
        http.request(request) do |response|
          case response
          when Net::HTTPSuccess
            return response.read_body(&body)
          when Net::HTTPRedirection
            if redirects.positive? && response["location"]
              return fetch(URI.join(uri, response["location"]).to_s, redirects - 1, &body)
            end
          end
          raise Error, "GitHub returned #{response.code} for #{address}"
        end
      end
    end

    def download_source(version, name)
      folder = File.join(@work, name)
      compressed = folder + ".tar.gz"
      File.open(compressed, "wb") do |file|
        fetch("https://codeload.github.com/rawfeed/rawfeed-jekyll/tar.gz/refs/tags/v#{version}") { |chunk| file.write(chunk) }
      end
      FileUtils.mkdir_p(folder)
      unpack(compressed, folder)
      folder
    rescue Error => e
      raise unless name == "base"

      raise Error, "#{e.message}. Provide the clean installed version with --base PATH."
    end

    def unpack(compressed, folder)
      root = nil
      seen = {}
      Zlib::GzipReader.open(compressed) do |gzip|
        Gem::Package::TarReader.new(gzip).each do |entry|
          next if entry.header.typeflag == "g" && entry.full_name == "pax_global_header"

          parts = entry.full_name.delete_suffix("/").split("/", -1)
          if parts.empty? || parts.any? { |part| ["", ".", ".."].include?(part) || part.match?(/[:\\\x00-\x1f]/) }
            raise Error, "Unsafe archive path #{entry.full_name.inspect}"
          end
          root ||= parts.first
          unless parts.shift == root && (entry.directory? || entry.file?)
            raise Error, "Unexpected archive entry #{entry.full_name}"
          end
          next if parts.empty? && entry.directory?
          raise Error, "Missing archive root" if parts.empty?

          destination = File.join(folder, *parts)
          raise Error, "Duplicate archive entry #{entry.full_name}" if seen[destination]
          seen[destination] = true
          if entry.directory?
            FileUtils.mkdir_p(destination)
          else
            FileUtils.mkdir_p(File.dirname(destination))
            File.open(destination, "wbx", entry.header.mode & 0o777) { |file| IO.copy_stream(entry, file) }
          end
        end
      end
    end

    def config?(path)
      path == "_config.yml" || path.match?(%r{\A_data/.*\.ya?ml\z})
    end

    def managed?(path)
      return true if config?(path) || path == "package.json"
      return false unless @checkout

      SOURCE_FILES.include?(path) || SOURCE_DIRS.any? { |dir| path.start_with?("#{dir}/") }
    end

    def read_source(root, path)
      candidate = checked_path(root, path)
      return unless File.exist?(candidate)
      raise Error, "Expected a file at #{candidate}" unless File.file?(candidate)

      File.binread(candidate)
    end

    def read_local(path)
      read_source(@project, path)
    end

    def checked_path(root, path)
      path.split("/").reduce(root) do |parent, part|
        target = File.join(parent, part)
        raise Error, "Symbolic link at #{target}" if File.symlink?(target)

        target
      end
    end

    def plan(target)
      changes = {}
      conflicts = []
      paths = [@old, @new].flat_map do |root|
        Dir.glob("**/*", base: root).select { |path| managed?(path) && File.file?(File.join(root, path)) }
      end
      paths.uniq.sort.each do |path|
        base = read_source(@old, path)
        release = read_source(@new, path)
        next if base == release

        local = read_local(path)
        begin
          merged = if config?(path)
                     merge_config(path, base, local, release)
                   else
                     merge_file(base, local, release)
                   end
          changes[path] = merged if local != merged
        rescue Error, Psych::Exception => e
          conflicts << "#{path}: #{e.message}"
        end
      end
      unless @checkout
        gemfile = read_local("Gemfile")
        unless gemfile && gemfile.scan(GEM_DECLARATION).length == 1
          conflicts << "Gemfile: expected one literal version requirement for the rawfeed gem"
        else
          changes["Gemfile"] = gemfile.sub(GEM_DECLARATION) do
            "#{$1}#{$2}#{target}#{$2}"
          end
        end
      end
      raise Error, conflicts.join("\n") unless conflicts.empty?

      changes.each_key { |path| puts "  #{path}" }
      puts "  Gemfile.lock (resolved by Bundler)"
      changes
    end

    def merge_file(base, local, release)
      return release if local == base || local == release
      return local if release == base
      raise Error, "both the project and release changed this file" unless [base, local, release].all?
      unless [base, local, release].all? { |data| data.dup.force_encoding("UTF-8").valid_encoding? && !data.include?("\0") }
        raise Error, "both the project and release changed this binary"
      end

      files = [local, base, release].each_with_index.map do |data, index|
        File.join(@work, "merge-#{index}").tap { |file| File.binwrite(file, data) }
      end
      output, error, status = Open3.capture3("git", "merge-file", "-p", *files, binmode: true)
      raise Error, (error.empty? ? "overlapping local and release changes" : error.strip) unless status.success?

      output
    end

    def merge_config(path, base, local, release)
      return local if release.nil? || (base && local.nil?)
      return release if local.nil?

      documents = [base || "{}", local, release].map { |data| yaml_mapping(data) }
      edits = []
      merge_mapping(path, *documents, edits, [])
      result = local.dup.force_encoding(Encoding::UTF_8)
      offsets = [0]
      result.each_line { |line| offsets << offsets.last + line.length }
      edits.each_with_index.sort_by { |(line, column, _), index| [line, column || 0, index] }
           .reverse_each do |(line, column, snippet), _|
        offset = offsets.fetch(line) + (column || 0)
        if column.nil? && offset.positive? && result[offset - 1] != "\n"
          snippet = "\n" + snippet
        end
        result.insert(offset, snippet)
      end
      yaml_mapping(result)
      result.b
    end

    def yaml_mapping(data)
      documents = Psych.parse_stream(data).children
      root = documents.first&.root
      unless documents.length == 1 && root.is_a?(Psych::Nodes::Mapping)
        raise Error, "expected one YAML mapping document"
      end

      root
    end

    def pairs(mapping)
      return {} unless mapping.is_a?(Psych::Nodes::Mapping)

      mapping.children.each_slice(2).each_with_object({}) do |(key, value), result|
        raise Error, "unsupported or duplicate YAML key" unless key.is_a?(Psych::Nodes::Scalar) && !result.key?(key.value)

        result[key.value] = [key, value]
      end
    end

    def merge_mapping(path, base, local, release, edits, parents)
      previous = pairs(base)
      existing = pairs(local)
      added = []
      pairs(release).each do |name, pair|
        key_path = parents + [name]
        if previous.key?(name)
          incoming = pair.last
          old_value = previous[name].last
          existing_value = existing[name]&.last
          if incoming.is_a?(Psych::Nodes::Mapping) && old_value.is_a?(Psych::Nodes::Mapping) && existing_value
            if existing_value.is_a?(Psych::Nodes::Mapping)
              merge_mapping(path, old_value, existing_value, incoming, edits, key_path)
            elsif additions?(old_value, incoming)
              raise Error, "cannot add keys below #{key_path.join('.')}"
            end
          end
        elsif !existing.key?(name)
          added.concat(pair)
          puts "  + #{path} #{key_path.join('.')}"
        end
      end
      return if added.empty?
      raise Error, "cannot determine inherited keys in #{parents.join('.')}" if existing.key?("<<")

      mapping = Psych::Nodes::Mapping.new
      mapping.style = local.style
      mapping.children.concat(added)
      stream = Psych::Nodes::Stream.new
      document = Psych::Nodes::Document.new
      document.implicit = true
      stream.children << document
      document.children << mapping
      if local.style == Psych::Nodes::Mapping::FLOW
        snippet = stream.yaml.strip.delete_prefix("{").delete_suffix("}")
        separator = local.children.empty? ? "" : ", "
        edits << [local.end_line, local.end_column - 1, separator + snippet]
        return
      end

      indent = " " * local.start_column
      ending = local.children.last
      line = ending.end_line + (ending.end_column.positive? ? 1 : 0)
      edits << [line, nil, stream.yaml.lines.map { |part| indent + part }.join]
    end

    def additions?(base, release)
      previous = pairs(base)
      pairs(release).any? do |name, (_, value)|
        !previous.key?(name) || (previous[name].last.is_a?(Psych::Nodes::Mapping) &&
          value.is_a?(Psych::Nodes::Mapping) && additions?(previous[name].last, value))
      end
    end

    def stage_bundle(changes, target)
      staged = File.join(@work, "bundle")
      FileUtils.mkdir_p(staged)
      if @checkout
        %w[Gemfile rawfeed.gemspec].each do |path|
          File.binwrite(File.join(staged, path), changes.fetch(path) { read_local(path) })
        end
        FileUtils.cp_r(File.join(@new, "lib"), staged)
        changes.each do |path, bytes|
          next unless path.start_with?("lib/")

          output = File.join(staged, path)
          if bytes
            FileUtils.mkdir_p(File.dirname(output))
            File.binwrite(output, bytes)
          else
            FileUtils.rm_f(output)
          end
        end
      else
        File.binwrite(File.join(staged, "Gemfile"), changes.fetch("Gemfile"))
      end
      lock = read_local("Gemfile.lock")
      File.binwrite(File.join(staged, "Gemfile.lock"), lock) if lock
      bundle_path = Dir.chdir(@project) { Bundler.settings["path"] } || ".bundle-cache/bundle"
      command_env = {
        "RAWFEED_DEV_PATH" => @checkout ? staged : nil,
        "BUNDLE_PATH" => File.expand_path(bundle_path, @project),
        "BUNDLE_FROZEN" => "false",
        "BUNDLE_DEPLOYMENT" => "false"
      }
      Bundler.with_unbundled_env do
        unless system(command_env, "bundle", "lock", "--update", "rawfeed", chdir: staged) &&
               system(command_env, "bundle", "install", chdir: staged)
          raise Error, "Bundler could not install RAWFeed #{target}"
        end
      end
      updated_lock = File.binread(File.join(staged, "Gemfile.lock"))
      unless updated_lock[/^    rawfeed \((\d+\.\d+\.\d+)\)$/, 1] == target
        raise Error, "Bundler resolved a different RAWFeed version"
      end

      changes["Gemfile.lock"] = updated_lock
    end

    def with_lock
      workspace = checked_path(@project, "tmp")
      FileUtils.mkdir_p(workspace)
      lock = checked_path(@project, "tmp/rawfeed-update.lock")
      File.open(lock, File::RDWR | File::CREAT, 0o600) do |handle|
        raise Error, "Another update is running" unless handle.flock(File::LOCK_EX | File::LOCK_NB)

        yield workspace
      end
    end

    def apply(changes, workspace, target)
      backup = Dir.mktmpdir("rawfeed-update-backup-", workspace)
      applied = []
      changes.each_key do |path|
        local = checked_path(@project, path)
        next unless File.file?(local)

        saved = File.join(backup, path)
        FileUtils.mkdir_p(File.dirname(saved))
        FileUtils.cp(local, saved, preserve: true)
      end
      File.write(File.join(backup, "changes.json"), JSON.pretty_generate(changes.keys))

      begin
        changes.each do |path, data|
          local = checked_path(@project, path)
          mode = File.file?(local) ? File.stat(local).mode : source_mode(path)
          replace_file(local, data, mode)
          applied << path
        end
      rescue StandardError, Interrupt
        applied.reverse_each do |path|
          saved = File.join(backup, path)
          data = File.file?(saved) ? File.binread(saved) : nil
          replace_file(checked_path(@project, path), data, data ? File.stat(saved).mode : 0)
        end
        raise
      end
      puts "RAWFeed updated to #{target}. Backup: #{backup}"
    end

    def source_mode(path)
      original = File.join(@new, path)
      File.file?(original) ? File.stat(original).mode : 0o644
    end

    def replace_file(path, bytes, mode)
      unless bytes
        File.unlink(path)
        return
      end
      FileUtils.mkdir_p(File.dirname(path))
      Tempfile.create(".rawfeed-update-", File.dirname(path), binmode: true) do |file|
        file.write(bytes)
        file.chmod(mode & 0o777)
        file.close
        File.rename(file.path, path)
      end
    end
  end
end

Rawfeed::Update.run(ARGV) if $PROGRAM_NAME == __FILE__
