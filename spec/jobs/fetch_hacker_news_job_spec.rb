require "rails_helper"

RSpec.describe FetchHackerNewsJob, type: :job do
  let(:adapter) { instance_double(SearchSources::HackerNews) }
  let(:results) { [ SearchResult.build(title: "Ask HN: Rails or Node?", url: "https://news.ycombinator.com/item?id=1") ] }
  let(:tracker) { instance_double(SearchCompletionTracker, source_finished: nil) }

  before do
    allow(SearchSources::HackerNews).to receive(:new).and_return(adapter)
    allow(SearchCompletionTracker).to receive(:new).with("search-2").and_return(tracker)
    allow(SearchBroadcast).to receive(:source_replace)
  end

  it "broadcasts successful source results and marks the source complete" do
    allow(adapter).to receive(:call).with("rails").and_return(results)

    described_class.perform_now(search_id: "search-2", query: "rails")

    expect(SearchBroadcast).to have_received(:source_replace).with(
      search_id: "search-2",
      source: :hn,
      state: :complete,
      results: results
    )
    expect(tracker).to have_received(:source_finished).with(source: :hn, failed: false)
  end

  it "broadcasts failure and still marks the source finished" do
    allow(adapter).to receive(:call).and_raise(StandardError, "selector timeout")

    described_class.perform_now(search_id: "search-2", query: "rails")

    expect(SearchBroadcast).to have_received(:source_replace).with(
      search_id: "search-2",
      source: :hn,
      state: :failed,
      error: "selector timeout"
    )
    expect(tracker).to have_received(:source_finished).with(source: :hn, failed: true, error: "selector timeout")
  end
end
