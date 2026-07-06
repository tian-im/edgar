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

module Edgar
  class << self
    def http_client
      @http_client ||= HTTPClient.new
    end

    def http_client=(client)
      @http_client = client
    end

    def configure
      yield(self)
    end

    def Company(identifier)
      if identifier.is_a?(Integer) || identifier.to_s.match?(/^\d+$/)
        Company.new(cik: identifier.to_i)
      else
        Company.new(ticker: identifier.to_s)
      end
    end

    def get_filings(year, quarter)
      Filings.from_quarter(year, quarter)
    end

    def get_entity(cik)
      Entity.new(cik: cik)
    end

    def reset!
      @http_client = nil
    end

    def version
      VERSION
    end
  end
end
