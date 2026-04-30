SearchResult = Data.define(:title, :url, :snippet) do
  def self.build(title:, url:, snippet: nil)
    new(title: title.to_s.squish, url: url.to_s, snippet: snippet.to_s.squish.presence)
  end
end
