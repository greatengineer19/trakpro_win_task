require "rails_helper"

RSpec.describe SearchCompletionTracker do
  before do
    allow(SearchBroadcast).to receive(:completion_replace)
  end

  describe "#reset" do
    it "marks the search as running" do
      sr = SearchRequest.create!(id: "00000000-0000-0000-0000-000000000010", query: "rails")

      described_class.new("00000000-0000-0000-0000-000000000010").reset

      expect(sr.reload.status).to eq("running")
    end

    it "is a no-op when the search_id does not exist" do
      expect { described_class.new("nonexistent-id").reset }.not_to raise_error
    end
  end

  describe "#source_finished" do
    it "does not broadcast when the search_id is unknown" do
      described_class.new("nonexistent-id").source_finished(source: :youtube, failed: false)

      expect(SearchBroadcast).not_to have_received(:completion_replace)
    end

    it "persists source results and broadcasts completion after all three source jobs finish" do
      SearchRequest.create!(id: "00000000-0000-0000-0000-000000000001", query: "rails")

      tracker = described_class.new("00000000-0000-0000-0000-000000000001")
      tracker.reset

      tracker.source_finished(source: :youtube, failed: false)
      tracker.source_finished(source: :hn, failed: true, error: "timeout")

      expect(SearchBroadcast).not_to have_received(:completion_replace)

      tracker.source_finished(source: :reddit, failed: false)

      expect(SearchBroadcast).to have_received(:completion_replace).with(
        search_id: "00000000-0000-0000-0000-000000000001",
        failed_count: 1
      )
      search_request = SearchRequest.find("00000000-0000-0000-0000-000000000001")
      expect(search_request).to have_attributes(
        status: "completed",
        youtube_status: "succeeded",
        hacker_news_status: "failed",
        hacker_news_error: "timeout",
        reddit_status: "succeeded",
        completed_sources_count: 3,
        failed_sources_count: 1
      )
      expect(search_request.completed_at).to be_present
    end

    it "still broadcasts completion when all three sources fail" do
      SearchRequest.create!(id: "00000000-0000-0000-0000-000000000002", query: "rails")

      tracker = described_class.new("00000000-0000-0000-0000-000000000002")
      tracker.reset

      tracker.source_finished(source: :youtube, failed: true)
      tracker.source_finished(source: :hn, failed: true)
      tracker.source_finished(source: :reddit, failed: true)

      expect(SearchBroadcast).to have_received(:completion_replace).with(
        search_id: "00000000-0000-0000-0000-000000000002",
        failed_count: 3
      )
      expect(SearchRequest.find("00000000-0000-0000-0000-000000000002").status).to eq("failed")
    end
  end
end
