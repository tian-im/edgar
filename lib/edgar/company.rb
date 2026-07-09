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
      @financials ||= begin
        filing = find_latest_filing_by_form("10-K") ||
                 find_latest_filing_by_form("20-F") ||
                 find_latest_filing_by_form("40-F")
        if filing
          Financials.extract(filing) || Financials.new(cik: @cik)
        else
          Financials.new(cik: @cik)
        end
      end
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

    def annual_financials
      filing = latest_tenk
      return Financials.extract(filing) if filing

      %w[20-F 40-F].each do |form|
        f = find_latest_filing_by_form(form)
        return Financials.extract(f) if f
      end
      nil
    end

    def quarterly_financials
      filing = latest_tenq
      return Financials.extract(filing) if filing

      filing = find_latest_filing_by_form("6-K")
      return Financials.extract(filing) if filing

      nil
    end

    def business_category
      sic_str = sic.to_s
      return "Bank" if %w[6021 6022 6035 6036].include?(sic_str)
      return "Insurance Company" if %w[6311 6321 6331].include?(sic_str)
      return "REIT" if sic_str == "6798"

      et = data.entity_type.to_s.downcase
      return "Investment Manager" if et.include?("investment")
      return "Operating Company" if et == "operating"

      "Operating Company"
    end

    def fund?
      ["ETF", "Mutual Fund", "Closed-End Fund"].include?(business_category)
    end

    def operating_company?
      business_category == "Operating Company"
    end

    def financial_institution?
      ["Bank", "Insurance Company", "Investment Manager", "BDC"].include?(business_category)
    end

    def foreign?
      %w[Foreign Canadian].include?(filer_type)
    end

    def filer_type
      return "Domestic" if state_of_incorporation == "CA"
      return "Foreign" unless %w[CA DE FL IL MA MD NJ NY NV OH PA TX VA WA].include?(state_of_incorporation)

      "Domestic"
    end

    def to_s
      ticker_str = @ticker || tickers.first
      "#<Company #{ticker_str} (#{@cik})>"
    end

    def self.lookup_cik(ticker)
      return @ticker_cache[ticker.upcase] if @ticker_cache&.key?(ticker.upcase)

      data = load_company_data
      mapping = {}

      data.each do |entry|
        t = entry[:ticker]
        mapping[t] = entry[:cik]
      end

      cik = mapping[ticker.upcase]
      (@ticker_cache ||= {})[ticker.upcase] = cik if cik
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
      return @company_data_cache if @company_data_cache

      @company_data_cache = []
      url = Config.tickers_url
      raw = Edgar.http_client.download_json(url)

      raw.each_value do |entry|
        @company_data_cache << {
          cik: entry["cik_str"].to_i,
          ticker: entry["ticker"],
          title: entry["title"]
        }
      end

      @company_data_cache
    end

    def self.clear_search_cache!
      @company_data_cache = nil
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
