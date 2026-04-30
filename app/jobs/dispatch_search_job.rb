class DispatchSearchJob < ApplicationJob
  queue_as :default

  SOURCE_JOBS = [
    FetchYoutubeJob,
    FetchHackerNewsJob,
    FetchRedditJob
  ].freeze

  def perform(search_id:, query:)
    SearchCompletionTracker.new(search_id).reset

    SOURCE_JOBS.each do |job_class|
      job_class.perform_later(search_id:, query:)
    end
  end
end
