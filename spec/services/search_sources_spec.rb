require "rails_helper"

RSpec.describe "search source adapters" do
  describe "ADAPTER constants" do
    it "keeps every source behind the correct adapter class" do
      expect(FetchYoutubeJob::ADAPTER).to eq(SearchSources::Youtube)
      expect(FetchHackerNewsJob::ADAPTER).to eq(SearchSources::HackerNews)
      expect(FetchRedditJob::ADAPTER).to eq(SearchSources::Reddit)
    end

    it "keeps every source behind the correct SOURCE symbol" do
      expect(FetchYoutubeJob::SOURCE).to eq(:youtube)
      expect(FetchHackerNewsJob::SOURCE).to eq(:hn)
      expect(FetchRedditJob::SOURCE).to eq(:reddit)
    end
  end

  describe SearchSources::Reddit do
    describe "#browser_launch_args (DNS-over-HTTPS)" do
      it "includes DoH flags and injects resolved IPs so it does not depend on the system resolver" do
        adapter = described_class.new

        # Stub the private DoH lookup to avoid real network calls
        allow(adapter).to receive(:dns_over_https_ipv4).with("www.reddit.com").and_return("151.101.1.140")
        allow(adapter).to receive(:dns_over_https_ipv4).with("old.reddit.com").and_return("151.101.1.140")
        allow(adapter).to receive(:dns_over_https_ipv4).with("reddit.com").and_return("151.101.65.140")

        args = adapter.send(:browser_launch_args)

        expect(args).to include("--dns-over-https-mode=secure")
        expect(args).to include("--dns-over-https-templates=https://dns.google/dns-query{?dns}")
        expect(args).to include(
          "--host-resolver-rules=MAP www.reddit.com 151.101.1.140, MAP old.reddit.com 151.101.1.140, MAP reddit.com 151.101.65.140, EXCLUDE localhost"
        )
      end

      it "omits --host-resolver-rules when DoH lookup returns nothing" do
        adapter = described_class.new

        allow(adapter).to receive(:dns_over_https_ipv4).and_return(nil)

        args = adapter.send(:browser_launch_args)

        expect(args.any? { |a| a.start_with?("--host-resolver-rules") }).to be(false)
      end

      it "uses REDDIT_HOST_RESOLVER_RULES env var when set" do
        adapter = described_class.new

        with_env("REDDIT_HOST_RESOLVER_RULES" => "MAP www.reddit.com 1.2.3.4, EXCLUDE localhost") do
          args = adapter.send(:browser_launch_args)
          expect(args).to include("--host-resolver-rules=MAP www.reddit.com 1.2.3.4, EXCLUDE localhost")
        end
      end
    end
  end

  describe SearchSources::Base do
    it "limits results to 10" do
      expect(SearchSources::Base::LIMIT).to eq(10)
    end
  end
end

# Helper to temporarily set env vars within a block
def with_env(vars)
  original = vars.transform_keys(&:to_s).transform_values { |_k| ENV[_k] }
  vars.each { |k, v| ENV[k.to_s] = v }
  yield
ensure
  original.each { |k, v| v.nil? ? ENV.delete(k) : ENV[k] = v }
end
