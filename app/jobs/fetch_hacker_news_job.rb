class FetchHackerNewsJob < SourceSearchJob
  SOURCE = :hn
  ADAPTER = SearchSources::HackerNews
end
