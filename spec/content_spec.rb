# frozen_string_literal: true

require "spec_helper"
require "json"

RSpec.describe "Datelang month translation" do
  let(:translations) { JSON.parse(File.read(File.join(Rawfeed::ROOT, "assets", "json", "datelang.json"))) }
  let(:tag) { Rawfeed::Datelang::Main.allocate }

  it "translates full month names in one pass (March is not corrupted)" do
    expect(tag.send(:replace_months, "March 5, 2025", translations["pt_PT"], :full)).to eq("Março 5, 2025")
  end

  it "translates June and July without doubling the replacement" do
    expect(tag.send(:replace_months, "June 10 / July 1", translations["pt_PT"], :full)).to eq("Junho 10 / Julho 1")
  end
end

RSpec.describe "Datelang arguments" do
  let(:tag) { Rawfeed::Datelang::Main.allocate }
  let(:context) { Liquid::Context.new({}, {}, {}) }

  it "keeps a quoted format that contains spaces" do
    expect(tag.send(:parse_args, 'date:"2025-01-31" format:"%d %B %Y"', context))
      .to eq(date: "2025-01-31", format: "%d %B %Y")
  end

  it "reads a quoted literal date that contains a colon" do
    expect(tag.send(:parse_args, '"2024-01-01 10:00"', context)).to eq(date: "2024-01-01 10:00")
  end
end
