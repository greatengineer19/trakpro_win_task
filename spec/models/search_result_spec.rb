require "rails_helper"

RSpec.describe SearchResult do
  describe ".build" do
    it "squishes whitespace from title and snippet" do
      result = described_class.build(
        title: "  Rails  Tips  ",
        url: "https://example.com",
        snippet: "  A   great   read  "
      )

      expect(result.title).to eq("Rails Tips")
      expect(result.snippet).to eq("A great read")
    end

    it "coerces title and url to strings" do
      result = described_class.build(title: nil, url: nil)

      expect(result.title).to eq("")
      expect(result.url).to eq("")
    end

    it "sets snippet to nil when blank" do
      result = described_class.build(title: "T", url: "https://x.com", snippet: "   ")

      expect(result.snippet).to be_nil
    end

    it "preserves a non-blank snippet" do
      result = described_class.build(title: "T", url: "https://x.com", snippet: "Hello")

      expect(result.snippet).to eq("Hello")
    end
  end
end
