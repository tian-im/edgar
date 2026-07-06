# frozen_string_literal: true

require "zeitwerk"
require "json"
require "zlib"
require "stringio"
require "date"

loader = Zeitwerk::Loader.for_gem
loader.inflector.inflect(
  "http_client" => "HTTPClient",
  "xbrl" => "XBRL"
)
loader.setup

# Main entry point for the Edgar library providing SEC EDGAR filing access.
module Edgar
  class << self
    def http_client
      @http_client ||= HTTPClient.new
    end

    attr_writer :http_client

    def configure
      yield(self)
    end

    # rubocop:disable Naming/MethodName
    def Company(identifier)
      if identifier.is_a?(Integer) || identifier.to_s.match?(/^\d+$/)
        Company.new(cik: identifier.to_i)
      else
        Company.new(ticker: identifier.to_s)
      end
    end
    # rubocop:enable Naming/MethodName

    def get_filings(year, quarter)
      Filings.from_quarter(year, quarter)
    end

    def get_entity(cik)
      Entity.new(cik: cik)
    end

    def find_company(name, limit: 10)
      Company.search(name, limit: limit)
    end

    def reset!
      @http_client = nil
    end

    def version
      VERSION
    end
  end
end
