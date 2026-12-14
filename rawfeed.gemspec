# frozen_string_literal: true

require "open3"
require_relative "lib/rawfeed/core/version"

Gem::Specification.new do |spec|
  spec.name          = "rawfeed"
  spec.version       = Rawfeed::VERSION
  spec.authors       = ["William C. Canin"]
  spec.email         = ["hello.williamcanin@gmail.com"]

  spec.summary         = "A batteries-included Jekyll framework and CLI"
  spec.homepage        = "https://rawfeed.github.io/rawfeed-jekyll"
  spec.license         = "MIT"

  spec.required_ruby_version = ">= 3.0.0"

  # Vendor files the theme actually loads. Other files in assets/vendors (source maps, ESM and
  # RTL builds, unused Bootstrap CSS) are not shipped.
  vendor_files = %w[
    assets/vendors/bootstrap-5.2.3/css/bootstrap.min.css
    assets/vendors/bootstrap-5.2.3/js/bootstrap.bundle.min.js
    assets/vendors/chartjs-4.6.3/chart.umd.js
    assets/vendors/chartjs-4.6.3/LICENSE.md
    assets/vendors/fuse.min.js
  ].freeze

  include_dirs = %w[lib exe assets blog pixels _includes _layouts _sass _data _pixels _pages _posts]
  include_files = %w[
    Gemfile package.json .github/workflows/github-pages.yml.disabled
    .gitlab/ci/gitlab-pages.yml .editorconfig .hidden .gitignore
    404.html index.md _config.yml LICENSE README robots.txt
  ]

  # Archive installations still load the gemspec through Bundler.
  files = if File.exist?(File.join(__dir__, ".git"))
            output, status = Open3.capture2("git", "-C", __dir__, "ls-files", "--cached",
                                            "--others", "--exclude-standard", "-z")
            raise "Cannot list files for rawfeed.gemspec" unless status.success?

            output.split("\x00")
          else
            Dir.glob(["{#{include_dirs.join(',')}}/**/*", "{#{include_files.join(',')}}{,.txt,.md,.markdown}"],
                     base: __dir__).select { |file| File.file?(File.join(__dir__, file)) }
          end
  spec.files = files.select do |file|
    next false if file.start_with?("assets/vendors/") && !vendor_files.include?(file)

    include_dirs.any? { |dir| file.start_with?("#{dir}/") } ||
      include_files.any? { |name| file == name || file.match?(/^#{Regexp.escape(name)}\.(txt|md|markdown)$/i) }
  end
  spec.require_paths = ["lib"]

  spec.metadata["allowed_push_host"] = "https://rubygems.org"
  spec.metadata["rubygems_mfa_required"] = "true"
  spec.metadata["source_code_uri"] = "https://github.com/rawfeed/rawfeed-jekyll"
  spec.metadata["bug_tracker_uri"] = "https://github.com/rawfeed/rawfeed-jekyll/issues"
  spec.metadata["documentation_uri"] = "https://rawfeed.github.io/rawfeed-jekyll/docs/"
  spec.metadata["changelog_uri"]  = "https://rawfeed.github.io/rawfeed-jekyll/changelog/"

  # Executables
  spec.executables = ["rawfeed"]
  spec.bindir = "exe"

  # Core dependencies for the CLI to work
  spec.add_runtime_dependency "colorize", "~> 1.1.0"
  spec.add_runtime_dependency "jekyll", ">= 4.0", "< 5.0"

  # Jekyll plugins
  spec.add_runtime_dependency "jekyll-sitemap", "~> 1.4"
  spec.add_runtime_dependency "jekyll-feed", "~> 0.17.0"
  spec.add_runtime_dependency "jekyll-archives", "~> 2.3.0"
  spec.add_runtime_dependency "jekyll-paginate-v2", "~> 3.0.0"

  # utilities
  spec.add_runtime_dependency "rake", "~> 13.0"
  spec.add_runtime_dependency "uglifier", "~> 4.2.0"
  spec.add_runtime_dependency "logger", "~> 1.4"
  # liquid (a Jekyll dependency) requires bigdecimal, which Ruby 3.4 no longer ships as a default gem.
  spec.add_runtime_dependency "bigdecimal", ">= 3.1", "< 5"
  # Note: rubyzip is not a runtime dependency here. Jekyll requires each runtime dependency by its
  # gem name, and the library is loaded as "zip", so it would break every build. Sites declare it in
  # their Gemfile (`gem "rubyzip", require: "zip"`); `rawfeed backup` reports it if it is missing.

  # Jekyll and related gems are specified in the Gemfile created by the installer.
  # They are only needed when running Jekyll commands (serve, build) on the created site.
  # This keeps `gem install rawfeed` lightweight while ensuring all necessary
  # dependencies are available in the correct bundle context where they're used.

end
