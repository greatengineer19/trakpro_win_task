module SearchSources
  class HackerNews < Base
    private

    def url_for(query)
      "https://hn.algolia.com/?q=#{CGI.escape(query)}"
    end

    def wait_for_results(page)
      page.wait_for_selector(".Story, .Story_title, a[href*='item?id=']", timeout: DEFAULT_TIMEOUT_MS)
    end

    def extract_results(page)
      page.evaluate(<<~JS).map { |row| build_result(row.merge("url" => absolute_url(row["url"], base: "https://hn.algolia.com/"))) }
        () => Array.from(document.querySelectorAll('.Story, article'))
          .map((story) => {
            const title = story.querySelector('.Story_title a, a[href*="item?id="], a') || story.querySelector('.Story_title');
            const meta = story.querySelector('.Story_meta, .Story_text, p');

            return {
              title: title?.textContent,
              url: title?.href || title?.getAttribute('href') || '',
              snippet: meta?.textContent
            };
          })
          .filter((row) => row.title)
      JS
    end
  end
end
