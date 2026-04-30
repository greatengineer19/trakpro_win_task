require "rails_helper"

RSpec.describe "search source adapters" do
  it "keeps every source behind the adapter layer" do
    expect(FetchYoutubeJob::ADAPTER).to eq(SearchSources::Youtube)
    expect(FetchHackerNewsJob::ADAPTER).to eq(SearchSources::HackerNews)
    expect(FetchRedditJob::ADAPTER).to eq(SearchSources::Reddit)
  end

  it "launches reddit with DNS-over-HTTPS so it does not depend on the system resolver" do
    adapter = SearchSources::Reddit.new
    allow(adapter).to receive(:dns_over_https_ipv4).with("www.reddit.com").and_return("151.101.1.140")
    allow(adapter).to receive(:dns_over_https_ipv4).with("old.reddit.com").and_return("151.101.1.140")
    allow(adapter).to receive(:dns_over_https_ipv4).with("reddit.com").and_return("151.101.65.140")

    args = adapter.send(:browser_launch_args)

    expect(args).to include("--dns-over-https-mode=secure")
    expect(args).to include("--dns-over-https-templates=https://dns.google/dns-query{?dns}")
    expect(args).to include("--host-resolver-rules=MAP www.reddit.com 151.101.1.140, MAP old.reddit.com 151.101.1.140, MAP reddit.com 151.101.65.140, EXCLUDE localhost")
  end
end
