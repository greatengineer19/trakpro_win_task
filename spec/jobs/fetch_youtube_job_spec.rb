require "rails_helper"

RSpec.describe FetchYoutubeJob, type: :job do
  let(:adapter) { instance_double(SearchSources::Youtube) }
  let(:results) { [ SearchResult.build(title: "A video", url: "https://youtube.com/watch?v=1") ] }
  let(:tracker) { instance_double(SearchCompletionTracker, source_finished: nil) }

  before do
    allow(SearchSources::Youtube).to receive(:new).and_return(adapter)
    allow(SearchCompletionTracker).to receive(:new).with("search-1").and_return(tracker)
    allow(SearchBroadcast).to receive(:source_replace)
  end

  it "broadcasts successful source results and marks the source complete" do
    allow(adapter).to receive(:call).with("rails").and_return(results)

    described_class.perform_now(search_id: "search-1", query: "rails")

    expect(SearchBroadcast).to have_received(:source_replace).with(
      search_id: "search-1",
      source: :youtube,
      state: :complete,
      results: results
    )
    expect(tracker).to have_received(:source_finished).with(source: :youtube, failed: false)
  end

  it "broadcasts failure for one source and still marks it finished" do
    allow(adapter).to receive(:call).and_raise(StandardError, "browser timeout")

    described_class.perform_now(search_id: "search-1", query: "rails")

    expect(SearchBroadcast).to have_received(:source_replace).with(
      search_id: "search-1",
      source: :youtube,
      state: :failed,
      error: "browser timeout"
    )
    expect(tracker).to have_received(:source_finished).with(source: :youtube, failed: true, error: "browser timeout")
  end
end
