class FetchRedditJob < SourceSearchJob
  SOURCE = :reddit
  ADAPTER = SearchSources::Reddit
end
