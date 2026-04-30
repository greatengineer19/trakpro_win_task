require "json"
require "net/http"

module SearchSources
  class Reddit < Base
    DNS_TIMEOUT_SECONDS = 3
    GOOGLE_DOH_ENDPOINT = "https://dns.google/resolve".freeze
    IPV4_PATTERN = /\A(?:\d{1,3}\.){3}\d{1,3}\z/

    private

    def url_for(query)
      "https://www.reddit.com/search/?q=#{CGI.escape(query)}"
    end

    def browser_launch_args
      args = super + [
        "--dns-over-https-mode=secure",
        "--dns-over-https-templates=#{dns_over_https_template}"
      ]
      args << "--host-resolver-rules=#{reddit_host_resolver_rules}" if reddit_host_resolver_rules.present?
      args
    end

    def dns_over_https_template
      ENV.fetch("REDDIT_DOH_TEMPLATE", "https://dns.google/dns-query{?dns}")
    end

    def reddit_host_resolver_rules
      ENV["REDDIT_HOST_RESOLVER_RULES"].presence || google_dns_host_resolver_rules
    end

    def google_dns_host_resolver_rules
      www_ip = dns_over_https_ipv4("www.reddit.com")
      old_ip = dns_over_https_ipv4("old.reddit.com") || www_ip
      root_ip = dns_over_https_ipv4("reddit.com") || www_ip || old_ip
      return if old_ip.blank?

      [
        ("MAP www.reddit.com #{www_ip}" if www_ip.present?),
        ("MAP old.reddit.com #{old_ip}" if old_ip.present?),
        ("MAP reddit.com #{root_ip}" if root_ip.present?),
        "EXCLUDE localhost"
      ].compact.join(", ")
    end

    def dns_over_https_ipv4(hostname)
      uri = URI(GOOGLE_DOH_ENDPOINT)
      uri.query = URI.encode_www_form(name: hostname, type: "A")

      response = Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: DNS_TIMEOUT_SECONDS, read_timeout: DNS_TIMEOUT_SECONDS) do |http|
        http.get(uri)
      end
      return unless response.is_a?(Net::HTTPSuccess)

      JSON.parse(response.body).fetch("Answer", []).map { |answer| answer["data"] }.find { |data| data.match?(IPV4_PATTERN) }
    rescue JSON::ParserError, KeyError, SocketError, Timeout::Error, SystemCallError
      nil
    end

    def wait_for_results(page)
      # wait for ANY post-like element, more forgiving
      page.wait_for_selector(
        "a[data-testid='post-title-text'], a[data-testid='post-title']",
        timeout: 30_000,
        state: "attached"  # less strict than visible
      )
    end

    def extract_results(page)
      page.evaluate(<<~JS).map { |row| build_result(row.merge("url" => absolute_url(row["url"], base: "https://www.reddit.com/"))) }
        () => {
          const seen = new Set();

          return Array.from(document.querySelectorAll('a[data-testid="post-title-text"], a[data-testid="post-title"]'))
            .map((anchor) => ({
              title: anchor.getAttribute('aria-label') || anchor.textContent,
              url: anchor.href || anchor.getAttribute('href') || '',
              snippet: anchor.closest('article, shreddit-post, search-telemetry-tracker')?.textContent
            }))
            .filter((row) => row.title && row.url)
            .filter((row) => {
              if (seen.has(row.url)) return false;

              seen.add(row.url);
              return true;
            });
        }
      JS
    end
  end
end
