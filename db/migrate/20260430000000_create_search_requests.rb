class CreateSearchRequests < ActiveRecord::Migration[8.1]
  def change
    enable_extension "pgcrypto" unless extension_enabled?("pgcrypto")

    create_table :search_requests, id: :uuid do |t|
      t.string :query, null: false
      t.string :status, null: false, default: "queued"

      t.string :youtube_status, null: false, default: "pending"
      t.text :youtube_error
      t.string :hacker_news_status, null: false, default: "pending"
      t.text :hacker_news_error
      t.string :reddit_status, null: false, default: "pending"
      t.text :reddit_error

      t.integer :completed_sources_count, null: false, default: 0
      t.integer :failed_sources_count, null: false, default: 0
      t.datetime :started_at
      t.datetime :completed_at

      t.timestamps
    end

    add_index :search_requests, :created_at
    add_index :search_requests, :status
  end
end
