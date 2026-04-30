# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_04_30_000000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"
  enable_extension "pgcrypto"

  create_table "search_requests", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "completed_at"
    t.integer "completed_sources_count", default: 0, null: false
    t.datetime "created_at", null: false
    t.integer "failed_sources_count", default: 0, null: false
    t.text "hacker_news_error"
    t.string "hacker_news_status", default: "pending", null: false
    t.string "query", null: false
    t.text "reddit_error"
    t.string "reddit_status", default: "pending", null: false
    t.datetime "started_at"
    t.string "status", default: "queued", null: false
    t.datetime "updated_at", null: false
    t.text "youtube_error"
    t.string "youtube_status", default: "pending", null: false
    t.index ["created_at"], name: "index_search_requests_on_created_at"
    t.index ["status"], name: "index_search_requests_on_status"
  end
end
