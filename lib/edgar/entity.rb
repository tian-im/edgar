# frozen_string_literal: true

module Edgar
  # Base class wrapping SEC submissions API data for a CIK entity.
  class Entity
    attr_reader :cik

    def initialize(cik:, name: nil)
      @cik = cik.to_i
      @name = name
      @entity_data = nil
    end

    def name
      @name || data.name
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

    # rubocop:disable Metrics/ParameterLists
    def get_filings(form: nil, year: nil, quarter: nil, accession_number: nil,
                    _file_number: nil, filing_date: nil, date: nil,
                    amendments: nil, date_start: nil, date_end: nil,
                    _is_xbrl: nil, _is_inline_xbrl: nil, _sort_by: nil)
      # rubocop:enable Metrics/ParameterLists
      filings = if year && quarter
                  Filings.from_quarter(year, quarter)
                else
                  build_filings_from_submissions
                end

      filings = filings.filter(
        form: form,
        filing_date: filing_date || date,
        cik: @cik,
        amendments: amendments,
        date_start: date_start,
        date_end: date_end
      )

      if accession_number
        filing = filings.find { |f| f.accession_number == accession_number }
        return filing ? Filings.new([filing]) : Filings.new([])
      end

      filings
    end

    def to_s
      "#<Entity #{@cik}>"
    end

    private

    def build_filings_from_submissions
      recent = data.recent_filings
      forms = recent["form"] || []
      dates = recent["filingDate"] || []
      accs = recent["accessionNumber"] || []
      companies = recent["company"] || []

      entries = forms.each_with_index.map do |f, i|
        {
          cik: @cik,
          company: companies[i] || display_name,
          form: f,
          filing_date: dates[i],
          accession_number: accs[i]
        }
      end

      Filings.new(entries)
    end
  end
end
