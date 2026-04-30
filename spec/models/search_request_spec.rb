require "rails_helper"

RSpec.describe SearchRequest, type: :model do
  it "requires a query" do
    search_request = described_class.new(query: "")

    expect(search_request).not_to be_valid
    expect(search_request.errors[:query]).to be_present
  end
end
