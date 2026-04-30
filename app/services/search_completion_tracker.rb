class SearchCompletionTracker
  def initialize(search_id)
    @search_id = search_id
  end

  def reset
    search_request&.mark_started!
  end

  def source_finished(source:, failed:, error: nil)
    return if search_request.blank?
    return unless search_request.mark_source_finished!(source, failed:, error:)

    SearchBroadcast.completion_replace(
      search_id:,
      failed_count: search_request.failed_sources_count
    )
  end

  private

  attr_reader :search_id

  def search_request
    @search_request ||= SearchRequest.find_by(id: search_id)
  end
end
