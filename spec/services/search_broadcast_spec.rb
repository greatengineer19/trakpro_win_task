require "rails_helper"

RSpec.describe SearchBroadcast do
  describe ".channel" do
    it "namespaces the channel by search_id" do
      expect(described_class.channel("abc-123")).to eq("searches:abc-123")
    end
  end

  describe ".source_dom_id" do
    it "builds a unique DOM id per search and source" do
      expect(described_class.source_dom_id("abc", :youtube)).to eq("search_abc_youtube")
      expect(described_class.source_dom_id("abc", :hn)).to eq("search_abc_hn")
      expect(described_class.source_dom_id("abc", :reddit)).to eq("search_abc_reddit")
    end
  end

  describe ".completion_dom_id" do
    it "builds a completion DOM id per search" do
      expect(described_class.completion_dom_id("abc")).to eq("search_abc_completion")
    end
  end

  describe ".source_label" do
    it "returns human-readable labels for all sources" do
      expect(described_class.source_label(:youtube)).to eq("YouTube")
      expect(described_class.source_label(:hn)).to eq("Hacker News")
      expect(described_class.source_label(:reddit)).to eq("Reddit")
    end

    it "raises for unknown sources" do
      expect { described_class.source_label(:unknown) }.to raise_error(KeyError)
    end
  end
end
