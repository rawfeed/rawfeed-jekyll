# frozen_string_literal: true

require "tmpdir"
require "fileutils"
require "jekyll"

# Builds a small site with the real theme (layouts, includes, styles) and returns the generated files.
# The theme comes from the working tree through symlinks, so a spec never writes in the repository.
#
#   ThemeSite.build(posts: { "2025-01-01-a.md" => "---\nlayout: blog/post\n..." }) { |site| site.read("blog/a/index.html") }
class ThemeSite
  ROOT = File.expand_path("../..", __dir__)
  LINKED = %w[_layouts _includes _sass _data assets blog pixels].freeze

  attr_reader :source, :dest

  def self.build(**options)
    Dir.mktmpdir("rawfeed-site") do |dir|
      site = new(dir, **options)
      site.process
      yield site
    end
  end

  # files: extra files in the site, path => content. They replace the linked folder entries
  # when they have the same path, so a spec may override a data file (see #write_data).
  def initialize(dir, posts: {}, pages: {}, config: "", data: {}, files: {})
    @source = File.join(dir, "site")
    @dest = File.join(dir, "out")
    FileUtils.mkdir_p(@source)
    LINKED.each { |name| FileUtils.ln_s(File.join(ROOT, name), File.join(@source, name)) }
    FileUtils.cp(File.join(ROOT, "index.md"), @source)
    FileUtils.cp(File.join(ROOT, "404.html"), @source)
    FileUtils.cp(File.join(ROOT, "robots.txt"), @source)
    FileUtils.mkdir_p(File.join(@source, "_posts"))
    FileUtils.cp_r(File.join(ROOT, "_pages"), @source) # a copy: specs add their own pages
    FileUtils.mkdir_p(File.join(@source, "_pixels")) # a real folder: specs add their own pixels
    @config = config
    posts.each { |name, body| write(File.join("_posts", name), body) }
    pages.each { |name, body| write(File.join("_pages", name), body) }
    files.each { |name, body| write(name, body) }
    # A data override replaces the symlinked folder by a copy, then rewrites the one file.
    data.each { |name, yaml| override_data(name, yaml) }
  end

  def process
    base = File.read(File.join(ROOT, "_config.yml"))
    File.write(File.join(@source, "_config.yml"), "#{base}\n#{@config}\n")
    config = Jekyll.configuration(
      "source" => @source, "destination" => @dest, "quiet" => true, "skip_config_files" => false,
      "config" => File.join(@source, "_config.yml")
    )
    Jekyll::Site.new(config).process
  end

  def read(path)
    File.read(File.join(@dest, path), encoding: "UTF-8")
  end

  def exist?(path)
    File.exist?(File.join(@dest, path))
  end

  private

  def write(path, content)
    full = File.join(@source, path)
    File.delete(full) if File.symlink?(full)
    # Never write through a symlink: that would change the repository.
    parent = File.dirname(full)
    parent = File.dirname(parent) until File.exist?(parent)
    raise "refusing to write through a symlink: #{path}" unless File.realpath(parent).start_with?(File.realpath(@source))
    FileUtils.mkdir_p(File.dirname(full))
    File.write(full, content)
  end

  def override_data(name, yaml)
    link = File.join(@source, "_data")
    if File.symlink?(link)
      File.delete(link)
      FileUtils.cp_r(File.join(ROOT, "_data"), link)
    end
    FileUtils.mkdir_p(File.dirname(File.join(link, name)))
    File.write(File.join(link, name), yaml)
  end
end
