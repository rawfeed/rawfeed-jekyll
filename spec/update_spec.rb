# frozen_string_literal: true

require "spec_helper"
require_relative "../lib/rawfeed/command/update"

RSpec.describe Rawfeed::Update do
  around do |example|
    Dir.mktmpdir do |temporary|
      @project, @old, @release = %w[project old release].map do |name|
        File.join(temporary, name).tap { |directory| Dir.mkdir(directory) }
      end
      example.run
    end
  end

  def write(root, relative, contents)
    path = File.join(root, relative)
    FileUtils.mkdir_p(File.dirname(path))
    File.write(path, contents)
  end

  def prepare(checkout: true, dry_run: false)
    { @project => "1.0.0", @old => "1.0.0", @release => "1.1.0" }.each do |root, version|
      write(root, "package.json", '{"name":"rawfeed-jekyll"}')
      write(root, "_config.yml", "title: rawfeed\n")
      next if root == @project && !checkout

      write(root, "rawfeed.gemspec", 'spec.name = "rawfeed"')
      write(root, described_class::VERSION_FILE, "  VERSION = \"#{version}\"\n")
    end

    update = described_class.new(project: @project, base: @old, dry_run: dry_run)
    allow(update).to receive(:fetch).with("#{described_class::API}/releases/latest")
                                   .and_return('{"tag_name":"v1.1.0"}')
    allow(update).to receive(:download_source).with("1.1.0", "release").and_return(@release)
    update
  end

  it "keeps comments, false, lists and removed fields while inserting only new fields" do
    update = prepare
    path = "_data/screen/home.yml"
    write(@old, path, "terminal:\n  enabled: true\n  links: [old]\n  obsolete: true\n")
    write(@project, path, "terminal:\n  enabled: false # my preference\n  links: [mine]\n")
    write(@release, path, "terminal:\n  enabled: true\n  links: [old, new]\n  obsolete: true\n  extra: {echo: command}\n")
    write(@project, "_posts/local.md", "Keep this post")
    allow(update).to receive(:stage_bundle)

    expect { update.run }.to output(/terminal.extra/).to_stdout
    expect(File.read(File.join(@project, path))).to eq(
      "terminal:\n  enabled: false # my preference\n  links: [mine]\n  extra: {echo: command}\n"
    )
    expect(File.read(File.join(@project, "_posts/local.md"))).to eq("Keep this post")
    expect(Dir.glob(File.join(@project, "tmp/rawfeed-update-backup-*/#{path}")).length).to eq(1)
  end

  it "ignores release documentation and development files while applying a code update" do
    update = prepare
    guide = "docs/user-guide/02-commands.md"
    write(@old, guide, "Previous guide")
    write(@old, "spec/release_spec.rb", "# Previous spec")
    write(@old, "Rakefile", "# Previous tasks")
    write(@project, guide, "Local guide")
    write(@release, guide, "Release guide")
    write(@release, "spec/release_spec.rb", "# Release spec")
    write(@release, "Rakefile", "# Release tasks")
    write(@release, "lib/feature.rb", "# Runtime code")
    allow(update).to receive(:stage_bundle)

    expect { update.run }.to output(/lib\/feature.rb/).to_stdout
    expect(File.read(File.join(@project, guide))).to eq("Local guide")
    expect(File.exist?(File.join(@project, "spec/release_spec.rb"))).to be(false)
    expect(File.exist?(File.join(@project, "Rakefile"))).to be(false)
    manifest = Dir.glob(File.join(@project, "tmp/rawfeed-update-backup-*/changes.json")).fetch(0)
    expect(JSON.parse(File.read(manifest))).to contain_exactly(described_class::VERSION_FILE, "lib/feature.rb")
  end

  it "reports conflicts without applying a non-conflicting config update" do
    update = prepare
    write(@old, "lib/feature.rb", "feature = :base\n")
    write(@project, "lib/feature.rb", "feature = :local\n")
    write(@release, "lib/feature.rb", "feature = :new\n")
    write(@release, "_config.yml", "title: rawfeed\nextra: echo\n")

    expect(update).not_to receive(:stage_bundle)
    expect { update.run }.to raise_error(described_class::Error, /lib\/feature.rb: overlapping/)
    expect(File.read(File.join(@project, "_config.yml"))).to eq("title: rawfeed\n")
  end

  it "leaves local files alone when dependency resolution fails" do
    update = prepare
    write(@release, "_config.yml", "title: rawfeed\nextra: echo\n")
    allow(update).to receive(:stage_bundle).and_raise(described_class::Error, "Bundler failed")

    expect { update.run }.to raise_error(described_class::Error, /Bundler failed/)
    expect(File.read(File.join(@project, "_config.yml"))).to eq("title: rawfeed\n")
  end

  it "simulates a site using the gem without writing to the site or resolving dependencies" do
    update = prepare(checkout: false, dry_run: true)
    write(@project, "Gemfile", "gem \"rawfeed\", \"~> 1.0\"\n")
    write(@project, "Gemfile.lock", "GEM\n  specs:\n    rawfeed (1.0.0)\n")
    write(@project, "_config.yml", "title: My site\n")
    write(@release, "_config.yml", "title: rawfeed\nextra: echo\n")

    expect(update).not_to receive(:stage_bundle)
    expect { update.run }.to output(/Gemfile/).to_stdout
    expect(File.read(File.join(@project, "_config.yml"))).to eq("title: My site\n")
    expect(File.exist?(File.join(@project, "tmp"))).to be(false)
  end
end
