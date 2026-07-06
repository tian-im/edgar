# frozen_string_literal: true

module Edgar
  # Base class wrapping SEC submissions API data for a CIK entity.
  class Entity
    attr_reader :cik, :name

    def initialize(cik:, name: nil)
      @cik = cik.to_i
      @name = name
      @entity_data = nil
    end

    def data
      @data ||= EntityData.new(cik: @cik)
    end

    def display_name
      data.name
    end

    def company?
      data.company?
    end

    def individual?
      data.individual?
    end

    def not_found?
      data.not_found?
    end

    def mailing_address
      data.mailing_address
    end

    def business_address
      data.business_address
    end

    def get_filings(form: nil, year: nil, quarter: nil, accession_number: nil, _filing_date: nil, _amendments: true)
      filings = if year && quarter
                  Filings.from_quarter(year, quarter)
                else
                  Filings.new([], original_state: {})
                end

      filings = filings.filter(form: form) if form
      filings = filings.filter(cik: @cik)

      if accession_number
        filing = filings.find { |f| f.accession_number == accession_number }
        return filing ? Filings.new([filing]) : Filings.new([])
      end

      filings
    end

    def to_s
      "#<Entity #{@cik}>"
    end
  end
end
