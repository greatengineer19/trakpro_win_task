class SourceSearchJob < ApplicationJob
  queue_as :default

  def perform(search_id:, query:)
    results = adapter_class.new.call(query)

    SearchBroadcast.source_replace(
      search_id:,
      source: source,
      state: :complete,
      results: results
    )
    SearchCompletionTracker.new(search_id).source_finished(source:, failed: false)
  rescue StandardError => error
    Rails.logger.warn("#{self.class.name} failed: #{error.class}: #{error.message}")

    SearchBroadcast.source_replace(
      search_id:,
      source: source,
      state: :failed,
      error: error.message
    )
    SearchCompletionTracker.new(search_id).source_finished(source:, failed: true, error: error.message)
  end

  private

  def source
    self.class::SOURCE
  end

  def adapter_class
    self.class::ADAPTER
  end
end
