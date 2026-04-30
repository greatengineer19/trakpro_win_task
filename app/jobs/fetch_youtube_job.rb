class FetchYoutubeJob < SourceSearchJob
  SOURCE = :youtube
  ADAPTER = SearchSources::Youtube
end
