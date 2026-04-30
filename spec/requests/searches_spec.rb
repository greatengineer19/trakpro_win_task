require "rails_helper"

RSpec.describe "Searches", type: :request do
  before do
    ActiveJob::Base.queue_adapter = :test
  end

  after do
    clear_enqueued_jobs
  end

  describe "GET /" do
    it "renders the search box" do
      get root_path

      expect(response).to have_http_status(:success)
      expect(response.body).to include("Browser Search")
      expect(response.body).to include("Search YouTube, Hacker News, and Reddit")
    end
  end

  describe "POST /searches" do
    context "with a valid query" do
      it "records the query, enqueues the dispatch job, and renders ordered source frames" do
        post searches_path,
          params: { query: "rails hotwire" },
          headers: { "ACCEPT" => "text/vnd.turbo-stream.html" }

        expect(response).to have_http_status(:success)
        search_request = SearchRequest.find_by!(query: "rails hotwire")
        expect(search_request.status).to eq("queued")
        expect(DispatchSearchJob).to have_been_enqueued.with(
          search_id: search_request.id,
          query: "rails hotwire"
        )

        youtube_index = response.body.index("YouTube")
        hn_index      = response.body.index("Hacker News")
        reddit_index  = response.body.index("Reddit")

        expect([ youtube_index, hn_index, reddit_index ]).to all(be_present)
        expect(youtube_index).to be < hn_index
        expect(hn_index).to be < reddit_index
      end

      it "redirects to root when responding to HTML" do
        post searches_path, params: { query: "rails" }

        expect(response).to redirect_to(root_path)
      end
    end

    context "with a blank query" do
      it "does not enqueue any job and returns unprocessable_content" do
        post searches_path,
          params: { query: "" },
          headers: { "ACCEPT" => "text/vnd.turbo-stream.html" }

        expect(response).to have_http_status(:unprocessable_content)
        expect(DispatchSearchJob).not_to have_been_enqueued
        expect(SearchRequest.count).to eq(0)
      end
    end

    context "with a whitespace-only query" do
      it "treats it as blank and does not enqueue" do
        post searches_path,
          params: { query: "   " },
          headers: { "ACCEPT" => "text/vnd.turbo-stream.html" }

        expect(response).to have_http_status(:unprocessable_content)
        expect(DispatchSearchJob).not_to have_been_enqueued
        expect(SearchRequest.count).to eq(0)
      end
    end
  end
end
