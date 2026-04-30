module SearchSources
  class Youtube < Base
    private

    def url_for(query)
      "https://www.youtube.com/results?search_query=#{CGI.escape(query)}"
    end

    def wait_for_results(page)
      page.wait_for_selector("a#video-title, ytd-video-renderer", timeout: DEFAULT_TIMEOUT_MS)
    end

    def extract_results(page)
      page.evaluate(<<~JS).map { |row| build_result(row) }
        () => Array.from(document.querySelectorAll('a#video-title'))
          .map((anchor) => ({
            title: anchor.textContent,
            url: anchor.href,
            snippet: anchor.closest('ytd-video-renderer')?.querySelector('#description-text')?.textContent
          }))
          .filter((row) => row.title && row.url)
      JS
    end
  end
end
