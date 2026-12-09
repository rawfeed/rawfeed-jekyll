# frozen_string_literal: true

require "spec_helper"

RSpec.describe Rawfeed::Build::Minifier do
  describe ".minify_html_content" do
    it "keeps the code of inline scripts and styles, including line breaks" do
      input = "<script>// init\nfoo()</script>"
      expect(described_class.minify_html_content(input)).to eq(input)
    end

    it "keeps whitespace inside pre and code blocks" do
      input = "<pre>  keep\n  this </pre>"
      expect(described_class.minify_html_content(input)).to eq(input)
    end

    it "removes comments and collapses whitespace outside protected blocks" do
      input = "<p>a   b</p>\n<!-- x -->\n<p>c</p>"
      expect(described_class.minify_html_content(input)).to eq("<p>a b</p> <p>c</p>")
    end

    it "handles a protected block at the end of the document" do
      input = "<p>x</p>\n<style>\n a {}\n</style>"
      expect(described_class.minify_html_content(input)).to eq("<p>x</p> <style>\n a {}\n</style>")
    end
  end
end

RSpec.describe Rawfeed::Build::Cleaner do
  it "exits with status 1 when a path cannot be removed" do
    allow(FileUtils).to receive(:rm_r).and_raise(Errno::EACCES, "_site")
    allow(File).to receive(:exist?).and_call_original
    allow(File).to receive(:exist?).with("_site").and_return(true)

    expect { described_class.clean_project }.to raise_error(SystemExit) do |error|
      expect(error.status).to eq(1)
    end
  end
end
