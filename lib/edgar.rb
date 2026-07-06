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

    # rubocop:disable Naming/AccessorMethodName
    def set_identity(email)
      ENV["EDGAR_IDENTITY"] = email
      @http_client = nil
    end
    # rubocop:enable Naming/AccessorMethodName

    def get_filings(year, quarter)
      Filings.from_quarter(year, quarter)
    end

    # rubocop:disable Naming/AccessorMethodName
    def get_current_filings
      today = Date.today
      Filings.from_quarter(today.year, ((today.month - 1) / 3) + 1)
    end
    # rubocop:enable Naming/AccessorMethodName

    alias current_filings get_current_filings

    def get_entity(cik)
      Entity.new(cik: cik)
    end

    def find_company(name, limit: 10)
      Company.search(name, limit: limit)
    end

    def find(identifier)
      return nil unless identifier

      str = identifier.to_s.strip
      return Company.new(cik: str.to_i) if str.match?(/^\d{10}$/)
      return Company.new(cik: str.to_i) if str.match?(/^\d+$/) && str.length >= 6
      return Company.new(ticker: str) if str.match?(/^[A-Za-z]{1,5}$/)

      Company.search(str, limit: 1).first
    end

    def obj(filing)
      DataObjects.for(filing)
    end

    def reset!
      @http_client = nil
    end

    def version
      VERSION
    end
  end
end
