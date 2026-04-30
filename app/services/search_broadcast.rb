class SearchBroadcast
  SOURCES = %i[youtube hn reddit].freeze
  TOTAL_SOURCES = SOURCES.size

  LABELS = {
    youtube: "YouTube",
    hn: "Hacker News",
    reddit: "Reddit"
  }.freeze

  class << self
    def channel(search_id)
      "searches:#{search_id}"
    end

    def source_dom_id(search_id, source)
      "search_#{search_id}_#{source}"
    end

    def completion_dom_id(search_id)
      "search_#{search_id}_completion"
    end

    def completed_count_key(search_id)
      "searches/#{search_id}/completed_count"
    end

    def failed_count_key(search_id)
      "searches/#{search_id}/failed_count"
    end

    def source_label(source)
      LABELS.fetch(source.to_sym)
    end

    def source_replace(search_id:, source:, state:, results: [], error: nil)
      Turbo::StreamsChannel.broadcast_replace_to(
        channel(search_id),
        target: source_dom_id(search_id, source),
        partial: "searches/source",
        locals: { search_id:, source:, state:, results:, error: }
      )
    end

    def completion_replace(search_id:, failed_count:)
      Turbo::StreamsChannel.broadcast_replace_to(
        channel(search_id),
        target: completion_dom_id(search_id),
        partial: "searches/completion",
        locals: { search_id:, failed_count:, total_count: TOTAL_SOURCES }
      )
    end
  end
end
