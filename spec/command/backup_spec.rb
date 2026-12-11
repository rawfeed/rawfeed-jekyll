# frozen_string_literal: true

require "spec_helper"
require "tmpdir"

RSpec.describe Rawfeed::Backup do
  describe ".site" do
    context "when rawfeed.gemspec is present in the current directory" do
      it "exits with status 1 and prints an error" do
        allow(File).to receive(:exist?).and_call_original
        allow(File).to receive(:exist?).with("./rawfeed.gemspec").and_return(true)

        expect { described_class.site }.to raise_error(SystemExit) do |error|
          expect(error.status).to eq(1)
        end
      end
    end

    context "when destination directory does not exist" do
      it "exits with status 1 and prints an error" do
        allow(File).to receive(:exist?).and_call_original
        allow(File).to receive(:exist?).with("./rawfeed.gemspec").and_return(false)

        expect { described_class.site("-d", "/nonexistent/rawfeed-backup-dir") }.to raise_error(SystemExit) do |error|
          expect(error.status).to eq(1)
        end
      end
    end
  end

  describe ".parse_options (private)" do
    subject { described_class.send(:parse_options, args) }

    context "with --destination flag" do
      let(:args) { ["--destination", "/tmp/backups"] }

      it "parses the destination path" do
        expect(subject[:destination]).to eq("/tmp/backups")
      end
    end

    context "with -d shorthand" do
      let(:args) { ["-d", "/tmp/backups"] }

      it "parses the destination path" do
        expect(subject[:destination]).to eq("/tmp/backups")
      end
    end

    context "with --append flag" do
      let(:args) { ["--append", "extra/folder"] }

      it "collects the path in the append list" do
        expect(subject[:append]).to include("extra/folder")
      end
    end

    context "with no flags" do
      let(:args) { [] }

      it "returns nil destination and empty append list" do
        expect(subject[:destination]).to be_nil
        expect(subject[:append]).to be_empty
      end
    end

    context "with multiple --append flags" do
      let(:args) { ["--append", "dir1", "--append", "dir2"] }

      it "accumulates all append paths" do
        expect(subject[:append]).to eq(["dir1", "dir2"])
      end
    end
  end
end

RSpec.describe Rawfeed::Backup, ".create_backup" do
  it "includes posts, drafts, pages, pixels and the section pages of every language" do
    require "zip"
    Dir.mktmpdir("rawfeed-backup") do |dir|
      files = %w[_posts/pt-br/2025-01-01-a.md _drafts/b.md _pixels/2025-01-01-c.md _pages/pt-br/blog/index.md
                 _data/generic.yml blog/index.md pixels/index.md 404.html Gemfile _site/index.html]
      files.each do |file|
        FileUtils.mkdir_p(File.join(dir, File.dirname(file)))
        File.write(File.join(dir, file), "x")
      end
      zip = File.join(dir, "out.zip")
      allow($stdout).to receive(:puts)
      described_class.create_backup(dir, zip, [])
      names = Zip::File.open(zip) { |z| z.entries.map(&:name) }
      expect(names).to include(*files.reject { |f| f.start_with?("_site") })
      expect(names.grep(/_site/)).to be_empty
    end
  end
end
