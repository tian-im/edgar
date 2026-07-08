# frozen_string_literal: true

require "simplecov"
if ENV["TEST_ENV_NUMBER"]
  SimpleCov.command_name "rspec-#{ENV['TEST_ENV_NUMBER']}"
  SimpleCov.merge_timeout 3600
end
SimpleCov.start do
  add_filter "/spec/"
  minimum_coverage 100 unless ENV["INTEGRATION"]
end

require "bundler/setup"
require "edgar"
require "webmock/rspec"
require "vcr"
require "json"
require "date"
require "stringio"
require "zlib"
require "nokogiri"

WebMock.disable_net_connect!

VCR.configure do |config|
  config.cassette_library_dir = "spec/cassettes"
  config.hook_into :webmock
  config.configure_rspec_metadata!
  config.ignore_localhost = true
  config.default_cassette_options = {
    record: :once,
    match_requests_on: %i[method uri]
  }
  # Ignore requests for filing document URLs that are never recorded in VCR
  # cassettes. This covers:
  #   - The synthetic filing accession used in unit-test stubs (0000320193-24-000123)
  #   - XBRL taxonomy files (cal.xml, def.xml, lab.xml, pre.xml) which are too
  #     large and numerous to record in cassettes
  config.ignore_request do |request|
    uri = request.uri
    uri.include?("0000320193-24-000123") ||
      uri.include?("000032019324000123") ||
      uri.match?(/_(cal|def|lab|pre)\.xml/) ||
      uri.match?(%r{submissions/CIK\d+-submissions-\d+\.json})
  end
  config.filter_sensitive_data("<EDGAR_IDENTITY>") { Edgar::Config.user_agent }
  config.filter_sensitive_data("<BEARER_TOKEN>") do |interaction|
    interaction.request.headers["Authorization"]&.first
  end
end

RSpec.configure do |config|
  config.expect_with :rspec do |expectations|
    expectations.include_chain_clauses_in_custom_matcher_descriptions = true
  end

  config.mock_with :rspec do |mocks|
    mocks.verify_partial_doubles = true
  end

  config.shared_context_metadata_behavior = :apply_to_host_groups

  config.before(:each) do
    Edgar.reset!
    Edgar.http_client = Edgar::HTTPClient.new(retries: 0)
  end
end

def stub_sec_json(url, body)
  stub_request(:get, url)
    .to_return(status: 200, body: body.to_json, headers: { "Content-Type" => "application/json" })
end

def stub_sec_text(url, body)
  stub_request(:get, url)
    .to_return(status: 200, body: body, headers: {})
end

def stub_sec_gzip(url, body)
  io = StringIO.new.tap(&:binmode)
  gz = Zlib::GzipWriter.new(io)
  gz.write(body)
  gz.close
  stub_request(:get, url)
    .to_return(status: 200, body: io.string, headers: { "Content-Encoding" => "gzip" })
end

def stub_filing(filing)
  url = filing.homepage_url
  stub_request(:get, url).to_return(status: 200, body: "<html><body>Filing</body></html>", headers: { "Content-Type" => "text/html" })
  text_url = filing.text_url
  stub_request(:get, text_url).to_return(status: 200, body: "SEC-HEADER-TEST", headers: {})
  doc_url = filing.filing_url
  stub_request(:get, doc_url).to_return(status: 200, body: "<html><body>Doc</body></html>", headers: { "Content-Type" => "text/html" })
  # Stub XBRL-related files under the filing's base directory
  base_url = filing.base_dir
  stub_request(:get, %r{\A#{Regexp.escape(base_url)}/}).to_return(status: 404, body: "")
end

def stub_sec_error(url, status: 500)
  stub_request(:get, url)
    .to_return(status: status, body: "error")
end

def build_filing(overrides = {})
  defaults = {
    cik: 320_193,
    company: "Apple Inc.",
    form: "10-K",
    filing_date: Date.new(2024, 9, 28),
    accession_number: "0000320193-24-000123"
  }
  Edgar::Filing.new(**defaults, **overrides)
end

def stub_tickers
  stub_sec_json(
    Edgar::Config.tickers_url,
    { "0" => { "cik_str" => 320_193, "ticker" => "AAPL" } }
  )
end

def stub_submissions
  stub_sec_json(
    Edgar::Config.submissions_url(320_193),
    {
      "name" => "Apple Inc.",
      "tickers" => ["AAPL"],
      "exchanges" => ["Nasdaq"],
      "sic" => 3571,
      "sicDescription" => "Electronic Computers",
      "entityType" => "operating",
      "category" => "Large accelerated filer",
      "fiscalYearEnd" => "0930",
      "ein" => "12-3456789",
      "phone" => "(123) 456-7890",
      "website" => "https://apple.com",
      "description" => "Consumer electronics",
      "stateOfIncorporation" => "CA",
      "addresses" => {
        "mailing" => { "street1" => "1 Apple Park Way", "city" => "Cupertino", "stateOrCountry" => "CA",
                       "zipCode" => "95014" },
        "business" => { "street1" => "1 Apple Park Way", "city" => "Cupertino", "stateOrCountry" => "CA",
                        "zipCode" => "95014" }
      },
      "filings" => {
        "recent" => { "form" => %w[10-K 10-Q], "filingDate" => %w[2024-09-28 2024-08-01],
                      "accessionNumber" => %w[0000320193-24-000123 0000320193-24-000456] }
      }
    }
  )
end
