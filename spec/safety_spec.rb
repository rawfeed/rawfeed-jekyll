# frozen_string_literal: true

require "spec_helper"
require "tmpdir"

RSpec.describe "Path and input safety" do
  describe Rawfeed::Backup do
    it "rejects --append paths that leave the project" do
      Dir.mktmpdir do |root|
        Dir.chdir(root) do
          expect(described_class.send(:safe_project_path, ".", "../outside")).to be_nil
          expect(described_class.send(:safe_project_path, ".", "assets")).to end_with("/assets")
        end
      end
    end

    it "exits with an error when -d has no value" do
      expect { described_class.send(:parse_options, ["-d"]) }.to raise_error(SystemExit)
    end
  end

  describe Rawfeed::Installer do
    it "refuses a target that is the gem source folder" do
      expect(described_class.inside_gem?(Rawfeed::Installer.gem_root, Rawfeed::Installer.gem_root)).to be(true)
    end

    it "allows an unrelated folder" do
      expect(described_class.inside_gem?(Dir.tmpdir, Rawfeed::Installer.gem_root)).to be(false)
    end
  end

  describe "with_class filter" do
    it "escapes the class name but keeps the HTML content" do
      filter = Class.new { include Rawfeed::AddClassHtml }.new
      expect(filter.with_class("<b>x</b>", 'a"onmouseover=1')).to eq('<span class="a&quot;onmouseover=1"><b>x</b></span>')
    end
  end
end
