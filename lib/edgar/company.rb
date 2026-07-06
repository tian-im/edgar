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

    def website
      data.website
    end

    def phone
      data.phone
    end

    def state_of_incorporation
      data.state_of_incorporation
    end

    def description
      data.description
    end

    def financials
      Financials.new(cik: @cik)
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
    COMPANY_DATA_CACHE = [] # rubocop:disable Style/MutableConstant

    def self.lookup_cik(ticker)
      return TICKER_CACHE[ticker.upcase] if TICKER_CACHE.key?(ticker.upcase)

      data = load_company_data
      mapping = {}

      data.each do |entry|
        t = entry[:ticker]
        mapping[t] = entry[:cik]
      end

      cik = mapping[ticker.upcase]
      TICKER_CACHE[ticker.upcase] = cik if cik
      cik
    end

    def self.search(query, limit: 10)
      return [] if query.nil? || query.strip.empty?

      data = load_company_data
      q = query.strip.downcase

      matches = data.select do |entry|
        entry[:ticker].downcase.include?(q) ||
          entry[:title].downcase.include?(q)
      end

      matches.first(limit)
    end

    def self.load_company_data
      return COMPANY_DATA_CACHE unless COMPANY_DATA_CACHE.empty?

      url = Config.tickers_url
      raw = Edgar.http_client.download_json(url)

      raw.each_value do |entry|
        COMPANY_DATA_CACHE << {
          cik: entry["cik_str"].to_i,
          ticker: entry["ticker"],
          title: entry["title"]
        }
      end

      COMPANY_DATA_CACHE
    end

    def self.clear_search_cache!
      COMPANY_DATA_CACHE.clear
    end

    private_class_method :load_company_data

    private

    def find_latest_filing_by_form(form)
      recent = data.recent_filings
      forms = recent["form"] || []
      dates = recent["filingDate"] || []
      accs = recent["accessionNumber"] || []
      idx = forms.index(form)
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
