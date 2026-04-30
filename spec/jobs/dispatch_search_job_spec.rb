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
end
