require "cgi"
require "playwright"
require "uri"

module SearchSources
  class Base
    LIMIT = 10
    DEFAULT_TIMEOUT_MS = 12_000
    REDDIT_TIMEOUT_MS = 20_000

    def call(query)
      with_page do |page|
        page.goto(url_for(query), waitUntil: "domcontentloaded", timeout: DEFAULT_TIMEOUT_MS)
        wait_for_results(page)
        extract_results(page).first(LIMIT)
      end
    end

    private

    def with_page
      Playwright.create(**playwright_options) do |playwright|
        browser = playwright.chromium.launch(
          headless: true,
          args: browser_launch_args
        )
        context = browser.new_context(
          ignoreHTTPSErrors: true,
          userAgent: "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36",
          viewport: { width: 1280, height: 800 },
          locale: "en-US"
        )
        page = context.new_page

        # Hide webdriver fingerprint
        page.add_init_script(script: "Object.defineProperty(navigator, 'webdriver', {get: () => undefined})")

        begin
          yield page
        ensure
          browser.close
        end
      end
    end

    def browser_launch_args
      [
        "--no-sandbox",
        "--disable-blink-features=AutomationControlled"
      ]
    end

    def playwright_options
      executable = ENV["PLAYWRIGHT_CLI_EXECUTABLE_PATH"].presence || bundled_playwright_cli_path
      executable.present? ? { playwright_cli_executable_path: executable } : {}
    end

    def bundled_playwright_cli_path
      path = Rails.root.join("node_modules/.bin/playwright")
      path.exist? ? path.to_s : nil
    end

    def absolute_url(href, base:)
      return "" if href.blank?
      return href if href.match?(%r{\Ahttps?://})

      URI.join(base, href).to_s
    rescue URI::InvalidURIError
      ""
    end

    def build_result(row)
      SearchResult.build(
        title: row["title"],
        url: row["url"],
        snippet: row["snippet"]
      )
    end
  end
end
