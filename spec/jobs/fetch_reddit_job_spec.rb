require "rails_helper"

RSpec.describe FetchRedditJob, type: :job do
  let(:adapter) { instance_double(SearchSources::Reddit) }
  let(:results) { [ SearchResult.build(title: "r/rails: Hotwire tips", url: "https://www.reddit.com/r/rails/comments/abc") ] }
  let(:tracker) { instance_double(SearchCompletionTracker, source_finished: nil) }

  before do
    allow(SearchSources::Reddit).to receive(:new).and_return(adapter)
    allow(SearchCompletionTracker).to receive(:new).with("search-3").and_return(tracker)
    allow(SearchBroadcast).to receive(:source_replace)
  end

  it "broadcasts successful source results and marks the source complete" do
    allow(adapter).to receive(:call).with("hotwire").and_return(results)

    described_class.perform_now(search_id: "search-3", query: "hotwire")

    expect(SearchBroadcast).to have_received(:source_replace).with(
      search_id: "search-3",
      source: :reddit,
      state: :complete,
      results: results
    )
    expect(tracker).to have_received(:source_finished).with(source: :reddit, failed: false)
  end

  it "broadcasts failure and still marks the source finished" do
    allow(adapter).to receive(:call).and_raise(StandardError, "page not found")

    described_class.perform_now(search_id: "search-3", query: "hotwire")

    expect(SearchBroadcast).to have_received(:source_replace).with(
      search_id: "search-3",
      source: :reddit,
      state: :failed,
      error: "page not found"
    )
    expect(tracker).to have_received(:source_finished).with(source: :reddit, failed: true, error: "page not found")
  end
end
