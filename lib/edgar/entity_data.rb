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
      (recent_filings["form"] || []).length
    end

    def to_h
      @raw
    end

    private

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
