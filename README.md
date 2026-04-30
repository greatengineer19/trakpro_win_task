# Browser Search — Rails 8 + Hotwire + Playwright

A Rails 8 application that accepts a single search query and concurrently fetches the **top 10 results** from YouTube, Hacker News, and Reddit — all by driving a **real browser** via the Playwright Ruby client. Results stream back to the UI independently as each source completes, powered by Turbo Streams over Action Cable.

---

## Task Brief

> Build a Rails 8 + Hotwire app with a single search box. When the user submits a query, the app dispatches three concurrent jobs that fetch results from different sources by opening a real browser using the Playwright client. Results stream back to the frontend independently as each source completes.

**Sources** (top 10 results each):
- YouTube
- Hacker News (`hn.algolia.com`)
- Reddit

All three must be fetched by driving an actual browser via the Playwright client — **not** via HTTP scraping or APIs.

---

## Tech Stack

| Layer | Choice |
|---|---|
| Framework | Ruby on Rails 8.1 |
| Ruby | 3.4.2 |
| Frontend | Hotwire (Turbo Streams + Stimulus) |
| Browser automation | `playwright-ruby-client` + Chromium |
| Background jobs | Solid Queue |
| Action Cable | Solid Cable |
| Cache | Solid Cache |
| Database | PostgreSQL |
| Testing | RSpec |
| Linting | RuboCop (rails-omakase) |
| Deployment | Kamal + Docker |

---

## Architecture Overview

```
User submits query
      │
      ▼
SearchesController#create
  ├─ Persists SearchRequest (UUID)
  └─ Enqueues DispatchSearchJob
              │
              ├─ FetchYoutubeJob     ──► SearchSources::Youtube   (Playwright)
              ├─ FetchHackerNewsJob  ──► SearchSources::HackerNews (Playwright)
              └─ FetchRedditJob      ──► SearchSources::Reddit     (Playwright)
                        │ (each, independently)
                        ▼
              SearchBroadcast.source_replace
                (Turbo::StreamsChannel → browser)
                        │
                        ▼
              SearchCompletionTracker
                (marks source done, broadcasts completion banner)
```

### Key Design Decisions

- **Parallelism via job queue** — `DispatchSearchJob` enqueues all three source jobs with `perform_later`. Solid Queue runs multiple workers, so all three jobs execute concurrently with no shared threads.
- **Each job is independent** — a failure in one source is caught, logged, and broadcast as an error card; the other two continue unaffected.
- **Streaming via Turbo Streams** — each source has a pre-rendered DOM placeholder (`search_{id}_{source}`). When the job completes, `SearchBroadcast.source_replace` pushes a replace stream to that exact element.
- **Completion tracking** — `SearchCompletionTracker` uses the `SearchRequest` record to count finished sources and broadcasts a completion banner when all three are done.
- **Playwright adapter base class** — `SearchSources::Base` handles browser lifecycle (launch → new context → new page → close) and anti-detection fingerprinting (`navigator.webdriver` override). Source-specific adapters only implement `url_for`, `wait_for_results`, and `extract_results`.

---

## Project Structure

```
app/
├── controllers/
│   └── searches_controller.rb      # index + create (Turbo Stream response)
├── jobs/
│   ├── dispatch_search_job.rb      # fans out to the three source jobs
│   ├── source_search_job.rb        # base job: calls adapter, broadcasts result
│   ├── fetch_youtube_job.rb
│   ├── fetch_hacker_news_job.rb
│   └── fetch_reddit_job.rb
├── models/
│   ├── search_request.rb           # tracks per-search state + completion
│   └── search_result.rb            # value object returned by each adapter
├── services/
│   ├── search_broadcast.rb         # Turbo Stream broadcast helpers
│   ├── search_completion_tracker.rb
│   └── search_sources/
│       ├── base.rb                 # Playwright browser lifecycle + helpers
│       ├── youtube.rb
│       ├── hacker_news.rb
│       └── reddit.rb
└── views/searches/
    ├── index.html.erb              # search form
    ├── create.turbo_stream.erb     # streams loading placeholders on submit
    ├── _workspace.html.erb         # three source columns
    ├── _source.html.erb            # per-source result card (loading/complete/failed)
    ├── _completion.html.erb        # all-done banner
    └── _empty_state.html.erb

spec/
├── jobs/
│   ├── dispatch_search_job_spec.rb
│   └── fetch_youtube_job_spec.rb
└── services/
    ├── search_completion_tracker_spec.rb
    └── search_sources_spec.rb
```

---

## Getting Started

### Prerequisites

- Ruby 3.4.2
- PostgreSQL
- Node.js (for the Playwright CLI)

### Setup

```bash
# 1. Clone and install gems
git clone <repo-url>
cd trakpro_win_task
bundle install

# 2. Install Playwright CLI (Chromium)
npm install
npx playwright install chromium

# 3. Configure database
cp config/database.yml.example config/database.yml   # if applicable
bin/rails db:create db:migrate

# 4. Start the server + job worker
bin/rails server
bundle exec rake solid_queue:start   # in a separate terminal
```

The app is available at `http://localhost:3000`.

### Environment Variables

| Variable | Purpose | Default |
|---|---|---|
| `PLAYWRIGHT_CLI_EXECUTABLE_PATH` | Override Playwright CLI path | `node_modules/.bin/playwright` |
| `DATABASE_URL` | PostgreSQL connection string | from `config/database.yml` |

---

## Running Tests

```bash
bundle exec rspec
```

Test coverage includes:
- `DispatchSearchJob` — verifies all three source jobs are enqueued
- `FetchYoutubeJob` — integration test against the live Playwright adapter
- `SearchCompletionTracker` — unit tests for source-finish and completion broadcast logic
- `SearchSources` — adapter-level specs

---

## How Parallelism Works

```ruby
# dispatch_search_job.rb
SOURCE_JOBS = [FetchYoutubeJob, FetchHackerNewsJob, FetchRedditJob].freeze

def perform(search_id:, query:)
  SearchCompletionTracker.new(search_id).reset
  SOURCE_JOBS.each { |job_class| job_class.perform_later(search_id:, query:) }
end
```

`perform_later` pushes each job onto the Solid Queue. With multiple worker threads/processes configured, all three run concurrently. There is no blocking wait — the controller returns immediately after enqueuing `DispatchSearchJob`, and the browser streams results as each job completes.

---

## Playwright Adapter Pattern

All source adapters inherit from `SearchSources::Base`, which:

1. Launches a headless Chromium browser with anti-bot flags (`--disable-blink-features=AutomationControlled`)
2. Creates a browser context with a realistic User-Agent, viewport, and locale
3. Injects a script to mask `navigator.webdriver`
4. Yields the page to the subclass, then ensures the browser is closed

Subclasses only need to implement three methods:

```ruby
def url_for(query)   # → URL string
def wait_for_results(page)  # → wait for DOM readiness
def extract_results(page)   # → Array of { title:, url:, snippet: }
```

---

## Deployment

The app ships with a `Dockerfile` and Kamal configuration (`.kamal/`). To deploy:

```bash
kamal setup   # first time
kamal deploy  # subsequent deploys
```

---

## AI Workflow

This project was built with **Claude** (Anthropic) as the primary AI coding agent, following a TDD-first approach:

1. Specs were written before implementation for job dispatch and completion tracking logic
2. The Playwright adapter base class was extracted after the first working source adapter, to enforce DRY structure across all three
3. Turbo Stream DOM IDs and broadcast helpers were designed upfront to avoid coupling between jobs and views

---

## License

MIT
