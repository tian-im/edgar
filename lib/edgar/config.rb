# frozen_string_literal: true

module Edgar
  # SEC endpoint URLs, rate limit constants, and URL builder methods.
  module Config
    SEC_BASE_URL = "https://www.sec.gov"
    SEC_DATA_URL = "https://data.sec.gov"
    SEC_ARCHIVE_URL = "#{SEC_BASE_URL}/Archives/edgar".freeze

    EDGAR_RATE_LIMIT_PER_SEC = 9
    EDGAR_IDENTITY = ENV.fetch("EDGAR_IDENTITY", "SampleCompanyName sample.email@example.com")

    DEFAULT_TIMEOUT = 30
    DEFAULT_CONNECT_TIMEOUT = 10

    module_function

    def user_agent
      "#{EDGAR_IDENTITY} (Ruby edgar gem #{Edgar::VERSION})"
    end

    def submissions_url(cik)
      padded = cik.to_s.rjust(10, "0")
      "#{SEC_DATA_URL}/submissions/CIK#{padded}.json"
    end

    def company_facts_url(cik)
      padded = cik.to_s.rjust(10, "0")
      "#{SEC_DATA_URL}/api/xbrl/companyfacts/CIK#{padded}.json"
    end

    def full_index_url(year, quarter, type = "company")
      "#{SEC_ARCHIVE_URL}/full-index/#{year}/QTR#{quarter}/#{type}.gz"
    end

    def daily_index_url(year, quarter, date)
      "#{SEC_ARCHIVE_URL}/daily-index/#{year}/QTR#{quarter}/#{date}.idx"
    end

    def filing_homepage_url(cik, accession_number)
      "#{SEC_ARCHIVE_URL}/data/#{cik}/#{accession_number}-index.html"
    end

    def filing_text_url(cik, accession_number)
      no_dashes = accession_number.delete("-")
      "#{SEC_ARCHIVE_URL}/data/#{cik}/#{no_dashes}/#{accession_number}.txt"
    end

    def filing_dir_url(cik, accession_number)
      no_dashes = accession_number.delete("-")
      "#{SEC_ARCHIVE_URL}/data/#{cik}/#{no_dashes}"
    end

    def tickers_url
      "#{SEC_BASE_URL}/files/company_tickers.json"
    end

    def submissions_file_url(_cik, filename)
      "#{SEC_DATA_URL}/submissions/#{filename}"
    end
  end
end
