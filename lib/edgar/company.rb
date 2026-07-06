# frozen_string_literal: true

module Edgar
  # A company identified by ticker symbol, extending Entity with SEC lookup.
  class Company < Entity
    attr_reader :ticker

    def initialize(cik: nil, ticker: nil)
      if ticker
        @ticker = ticker.upcase
        cik ||= Company.lookup_cik(@ticker)
      end

      super(cik: cik)
    end

    def tickers
      data.tickers
    end

    def primary_ticker
      tickers.first
    end

    def exchanges
      data.exchanges
    end

    def sic
      data.sic
    end

    def industry
      data.sic_description
    end

    def fiscal_year_end
      data.fiscal_year_end
    end

    def financials
      facts = EntityFacts.new(cik: @cik)
      facts.income_statement if facts.available?
    end

    def facts
      @facts ||= EntityFacts.new(cik: @cik)
    end

    def latest_tenk
      find_latest_filing_by_form("10-K")
    end

    def latest_tenq
      find_latest_filing_by_form("10-Q")
    end

    def to_s
      ticker_str = @ticker || tickers.first
      "#<Company #{ticker_str} (#{@cik})>"
    end

    TICKER_CACHE = {} # rubocop:disable Style/MutableConstant

    def self.lookup_cik(ticker)
      return TICKER_CACHE[ticker.upcase] if TICKER_CACHE.key?(ticker.upcase)

      url = Config.tickers_url
      data = Edgar.http_client.download_json(url)
      mapping = {}

      data.each_value do |entry|
        t = entry["ticker"]
        mapping[t] = entry["cik_str"]
      end

      cik = mapping[ticker.upcase]
      TICKER_CACHE[ticker.upcase] = cik if cik
      cik
    end

    private

    def find_latest_filing_by_form(form)
      recent = data.recent_filings
      forms = recent["form"] || []
      dates = recent["filingDate"] || []
      accs = recent["accessionNumber"] || []
      idx = forms.rindex(form)
      return nil unless idx

      Filing.new(
        cik: @cik,
        company: display_name,
        form: form,
        filing_date: dates[idx],
        accession_number: accs[idx]
      )
    end
  end
end
