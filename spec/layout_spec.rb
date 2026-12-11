# frozen_string_literal: true

require "spec_helper"
require "tmpdir"

RSpec.describe Rawfeed::Layout do
  around do |example|
    Dir.mktmpdir do |dir|
      Dir.chdir(dir) do
        FileUtils.mkdir_p(%w[blog/tags pixels])
        example.run
      end
    end
  end

  let(:config) do
    "pagination:\n  enabled: true\n  debug: false\n"
  end

  # The backup is written once per process. Each example runs in its own folder, so reset that
  # memo here; otherwise an earlier example makes the backup look already written.
  before do
    described_class.instance_variable_set(:@backup_written, nil)
    File.write(Rawfeed::Layout::CONFIG_PATH, config)
  end

  it "changes the layout in the front matter only, keeping CRLF and body text" do
    File.binwrite("index.md", "---\r\nlayout: home\r\npublished: true\r\n---\r\nlayout: body text\r\n")
    described_class.home_blog
    expect(File.binread("index.md")).to eq("---\r\nlayout: blog/index\r\npublished: true\r\n---\r\nlayout: body text\r\n")
  end

  it "keeps an inline comment on the changed line" do
    File.write("pixels/index.md", "---\nlayout: pixels/index\npublished: true # keep\n---\n")
    described_class.pixels_index(false)
    expect(File.read("pixels/index.md")).to include("published: false # keep")
  end

  it "turns the section pages of every language off too" do
    File.write("pixels/index.md", "---\nlayout: pixels/index\npublished: true\n---\n")
    FileUtils.mkdir_p("_pages/pt-br/pixels")
    File.write("_pages/pt-br/pixels/index.md", "---\nlayout: pixels/index\npublished: true\n---\n")
    FileUtils.mkdir_p("_pages/es-es/pixels")
    File.write("_pages/es-es/pixels/index.md", "---\nlayout: pixels/index\n---\n") # no key: only a warning
    described_class.pixels_index(false)
    expect(File.read("_pages/pt-br/pixels/index.md")).to include("published: false")
    expect(File.read("pixels/index.md")).to include("published: false")
  end

  it "stops with an error when the key is missing from the front matter" do
    File.write("pixels/index.md", "---\nlayout: pixels/index\n---\n")
    expect { described_class.pixels_index(false) }.to raise_error(SystemExit)
  end

  it "saves the original config once, even when two changes run in one process" do
    described_class.change_yml("pagination", "enabled", false)
    described_class.change_yml("pagination", "enabled", true)
    expect(File.read("_config.yml.bak")).to eq(config)
  end

  it "keeps a comment line at column 0 inside the section" do
    File.write(Rawfeed::Layout::CONFIG_PATH, "pagination:\n# note\n  enabled: true\n")
    described_class.change_yml("pagination", "enabled", false)
    expect(File.read(Rawfeed::Layout::CONFIG_PATH)).to include("  enabled: false")
  end
end
