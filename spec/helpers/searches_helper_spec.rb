require "rails_helper"

RSpec.describe SearchesHelper, type: :helper do
  it "exposes user-facing source labels" do
    expect(helper.source_label(:hn)).to eq("Hacker News")
  end
end
