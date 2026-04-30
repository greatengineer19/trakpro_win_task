require "rails_helper"

RSpec.describe DispatchSearchJob, type: :job do
  before do
    ActiveJob::Base.queue_adapter = :test
  end

  after do
    clear_enqueued_jobs
  end

  it "fans out source jobs in youtube, hn, reddit order" do
    described_class.perform_now(search_id: "search-1", query: "rails")

    expect(enqueued_jobs.map { |job| job[:job] }).to eq([
      FetchYoutubeJob,
      FetchHackerNewsJob,
      FetchRedditJob
    ])
  end

  it "forwards search_id and query to every source job" do
    described_class.perform_now(search_id: "abc-123", query: "hotwire")

    enqueued_jobs.each do |job|
      args = job[:args].first
      expect(args).to include("search_id" => "abc-123", "query" => "hotwire")
    end
  end

  it "resets the tracker before enqueuing source jobs" do
    tracker = instance_double(SearchCompletionTracker, reset: nil)
    allow(SearchCompletionTracker).to receive(:new).with("search-1").and_return(tracker)

    described_class.perform_now(search_id: "search-1", query: "rails")

    expect(tracker).to have_received(:reset)
  end

  it "enqueues exactly three source jobs" do
    described_class.perform_now(search_id: "search-1", query: "rails")

    expect(enqueued_jobs.size).to eq(3)
  end
end
