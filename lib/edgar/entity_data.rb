# frozen_string_literal: true

module Edgar
  # Fetches and parses SEC submissions JSON for a CIK entity.
  class EntityData
    attr_reader :cik, :raw

    def initialize(cik:)
      @cik = cik.to_i
      @raw = fetch_data
    end

    def name
      @raw["name"]
    end

    def tickers
      @raw["tickers"] || []
    end

    def exchanges
      @raw["exchanges"] || []
    end

    def sic
      @raw["sic"]
    end

    def sic_description
      @raw["sicDescription"]
    end

    def ein
      @raw["ein"]
    end

    def entity_type
      @raw["entityType"]
    end

    def fiscal_year_end
      @raw["fiscalYearEnd"]
    end

    def phone
      @raw["phone"]
    end

    def website
      @raw["website"]
    end

    def description
      @raw["description"]
    end

    def category
      @raw["category"]
    end

    def state_of_incorporation
      @raw["stateOfIncorporation"]
    end

    def company?
      %w[operating company].include?(entity_type)
    end

    def individual?
      entity_type == "individual"
    end

    def bdc?
      entity_type == "bdc"
    end

    def not_found?
      @raw.key?("error") || @raw.empty?
    end

    def mailing_address
      addr = @raw.dig("addresses", "mailing")
      Address.new(addr) if addr
    end

    def business_address
      addr = @raw.dig("addresses", "business")
      Address.new(addr) if addr
    end

    def recent_filings
      @raw.dig("filings", "recent") || {}
    end

    def filing_count
      (all_filings_hash["form"] || []).length
    end

    def all_filings
      @all_filings ||= merge_all_filings
    end

    def filings_files
      @raw.dig("filings", "files") || []
    end

    def to_h
      @raw
    end

    private

    def all_filings_hash
      all_filings
    end

    def merge_all_filings
      result = deep_copy_filing_hash(recent_filings)
      filings_files.each do |file_entry|
        page = fetch_filings_page(file_entry["name"])
        next unless page

        merge_filing_hash(result, page)
      end
      result
    end

    def fetch_filings_page(filename)
      url = Config.submissions_file_url(@cik, filename)
      data = Edgar.http_client.download_json(url)
      # Paginated submission pages have the filing arrays at the top level
      # (not wrapped under "filings.recent" like the main page).
      page = data.dig("filings", "recent")
      page || data
    rescue StandardError => e
      warn "Failed to fetch submissions page #{filename}: #{e.message}"
      nil
    end

    def deep_copy_filing_hash(hash)
      return {} if hash.nil? || hash.empty?

      hash.each_with_object({}) do |(k, v), result|
        result[k] = v.is_a?(Array) ? v.dup : v
      end
    end

    def merge_filing_hash(target, source)
      return target unless source.is_a?(Hash)

      source.each do |key, values|
        next unless values.is_a?(Array)

        target[key] = if target[key].is_a?(Array)
                        target[key] + values
                      else
                        values.dup
                      end
      end
      target
    end

    def fetch_data
      url = Config.submissions_url(@cik)
      Edgar.http_client.download_json(url)
    rescue StandardError => e
      { "error" => e.message }
    end
  end

  # Mailing or business address parsed from SEC entity data.
  class Address
    attr_reader :street1, :street2, :city, :state_or_country, :zipcode, :state_or_country_desc

    def initialize(data)
      @street1 = data["street1"]
      @street2 = data["street2"]
      @city = data["city"]
      @state_or_country = data["stateOrCountry"]
      @zipcode = data["zipCode"]
      @state_or_country_desc = data["stateOrCountryDescription"]
    end

    def to_s
      parts = [@street1, @street2, @city, @state_or_country, @zipcode].compact
      parts.join(", ")
    end
  end
end
