require "rails_helper"

RSpec.describe SearchRequest, type: :model do
  it "raises when mark_started! is called while sources are in progress" do
    sr = SearchRequest.create!(query: "rails")
    sr.mark_started!
    sr.mark_source_finished!(:youtube, failed: false) # 1 of 3 sources done

    expect { sr.mark_started! }.to raise_error(
      ArgumentError,
      /mark_started! can only be called when no sources have been processed/
    )

    # state must remain unchanged
    expect(sr.reload).to have_attributes(
      status: "running",
      youtube_status: "succeeded",
      completed_sources_count: 1,
      failed_sources_count: 0
    )
  end

  describe "validations" do
    it "requires a query" do
      search_request = described_class.new(query: "")

      expect(search_request).not_to be_valid
      expect(search_request.errors[:query]).to be_present
    end

    it "rejects an invalid overall status" do
      search_request = described_class.new(query: "rails", status: "unknown")

      expect(search_request).not_to be_valid
    end
  end

  describe "#mark_started!" do
    it "transitions status to running and resets counters" do
      sr = described_class.create!(query: "rails")

      sr.mark_started!

      expect(sr.reload).to have_attributes(
        status: "running",
        completed_sources_count: 0,
        failed_sources_count: 0,
        youtube_status: "pending",
        hacker_news_status: "pending",
        reddit_status: "pending"
      )
      expect(sr.started_at).to be_present
      expect(sr.completed_at).to be_nil
    end
  end

  describe "#mark_source_finished!" do
    let(:sr) do
      record = described_class.create!(query: "rails")
      record.mark_started!
      record
    end

    it "marks a succeeded source and increments completed count" do
      sr.mark_source_finished!(:youtube, failed: false)

      expect(sr.reload).to have_attributes(
        youtube_status: "succeeded",
        completed_sources_count: 1,
        failed_sources_count: 0,
        status: "running"
      )
    end

    it "marks a failed source and increments failed count" do
      sr.mark_source_finished!(:hn, failed: true, error: "timeout")

      expect(sr.reload).to have_attributes(
        hacker_news_status: "failed",
        hacker_news_error: "timeout",
        completed_sources_count: 1,
        failed_sources_count: 1,
        status: "running"
      )
    end

    it "sets overall status to completed when all sources succeed" do
      sr.mark_source_finished!(:youtube, failed: false)
      sr.mark_source_finished!(:hn, failed: false)
      sr.mark_source_finished!(:reddit, failed: false)

      expect(sr.reload).to have_attributes(
        status: "completed",
        completed_sources_count: 3,
        failed_sources_count: 0
      )
      expect(sr.reload.completed_at).to be_present
    end

    it "sets overall status to failed when every source fails" do
      sr.mark_source_finished!(:youtube, failed: true)
      sr.mark_source_finished!(:hn, failed: true)
      sr.mark_source_finished!(:reddit, failed: true)

      expect(sr.reload.status).to eq("failed")
    end

    it "sets overall status to completed when at least one source succeeds" do
      sr.mark_source_finished!(:youtube, failed: true)
      sr.mark_source_finished!(:hn, failed: true)
      sr.mark_source_finished!(:reddit, failed: false)

      expect(sr.reload.status).to eq("completed")
    end

    it "returns true only when the last source finishes" do
      expect(sr.mark_source_finished!(:youtube, failed: false)).to be(false)
      expect(sr.mark_source_finished!(:hn, failed: false)).to be(false)
      expect(sr.mark_source_finished!(:reddit, failed: false)).to be(true)
    end
  end
end
