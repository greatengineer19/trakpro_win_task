class SearchRequest < ApplicationRecord
  OVERALL_STATUSES = %w[queued running completed failed].freeze
  SOURCES = {
    youtube: "youtube",
    hn: "hacker_news",
    reddit: "reddit"
  }.freeze

  STATUSES = %w[pending succeeded failed].freeze

  validates :query, presence: true
  validates :status, inclusion: { in: OVERALL_STATUSES }

  SOURCES.each_value do |source_name|
    validates "#{source_name}_status", inclusion: { in: STATUSES }
  end

  def mark_started!
    if completed_sources_count != 0 || failed_sources_count != 0
      raise ArgumentError, "mark_started! can only be called when no sources have been processed (completed: #{completed_sources_count}, failed: #{failed_sources_count})"
    end

    update!(
      status: "running",
      started_at: Time.current,
      completed_at: nil,
      completed_sources_count: 0,
      failed_sources_count: 0,
      youtube_status: "pending",
      youtube_error: nil,
      hacker_news_status: "pending",
      hacker_news_error: nil,
      reddit_status: "pending",
      reddit_error: nil
    )
  end

  def mark_source_finished!(source, failed:, error: nil)
    source_name = source_name_for(source)

    with_lock do
      update!({
        "#{source_name}_status" => failed ? "failed" : "succeeded",
        "#{source_name}_error" => failed ? error : nil
      })

      source_statuses = self.class::SOURCES.values.map { |name| public_send("#{name}_status") }
      completed_count = source_statuses.count { |status| status.in?(%w[succeeded failed]) }
      failed_count = source_statuses.count("failed")
      finished = completed_count == self.class::SOURCES.size

      update!(
        completed_sources_count: completed_count,
        failed_sources_count: failed_count,
        status: finished ? final_status(failed_count) : "running",
        completed_at: finished ? Time.current : nil
      )

      finished
    end
  end

  private

  def source_name_for(source)
    self.class::SOURCES.fetch(source.to_sym)
  end

  def final_status(failed_count)
    failed_count == self.class::SOURCES.size ? "failed" : "completed"
  end
end
