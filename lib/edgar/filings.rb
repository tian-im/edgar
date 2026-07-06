# frozen_string_literal: true

module Edgar
  # Enumerable collection of Filing objects with filter, sort, and summary.
  class Filings
    include Enumerable

    attr_reader :entries, :original_state

    def initialize(entries = [], original_state: {})
      @entries = entries.map do |e|
        if e.is_a?(Filing)
          e
        elsif e.is_a?(Hash) || e.is_a?(FilingIndex::IndexEntry)
          Filing.new(
            cik: e[:cik] || e["cik"],
            company: e[:company] || e["company"],
            form: e[:form] || e["form"],
            filing_date: e[:filing_date] || e["filing_date"],
            accession_number: e[:accession_number] || e["accession_number"]
          )
        end
      end.compact
      @original_state = original_state
    end

    def each(&block)
      @entries.each(&block)
    end

    def [](index)
      if index.is_a?(Integer)
        @entries[index]
      else
        @entries.find { |f| f.accession_number == index }
      end
    end

    def length
      @entries.length
    end

    def empty?
      @entries.empty?
    end

    def latest(count = 1)
      sorted = @entries.sort_by(&:filing_date).reverse
      Filings.new(sorted.first(count), original_state: @original_state)
    end

    def head(count = 10)
      Filings.new(@entries.first(count), original_state: @original_state)
    end

    def tail(count = 10)
      Filings.new(@entries.last(count), original_state: @original_state)
    end

    def sample(count = 1)
      Filings.new(@entries.sample(count), original_state: @original_state)
    end

    def filter(form: nil, _amendments: nil, filing_date: nil, cik: nil, _ticker: nil)
      filtered = @entries.select do |f|
        match = true
        match &= f.form == form if form
        match &= f.cik == cik.to_i if cik
        match &= f.filing_date == filing_date if filing_date
        match
      end

      Filings.new(filtered, original_state: @original_state)
    end

    def group_by_form
      @entries.group_by(&:form)
    end

    def to_a
      @entries.dup
    end

    def to_hashes
      @entries.map do |f|
        {
          cik: f.cik,
          company: f.company,
          form: f.form,
          filing_date: f.filing_date,
          accession_number: f.accession_number
        }
      end
    end

    def self.from_quarter(year, quarter, _type: "company")
      entries = FilingIndex.for(year, quarter)
      new(entries)
    end

    def self.from_years(years, quarters: [1, 2, 3, 4])
      years = Array(years)
      all = years.flat_map do |y|
        quarters.flat_map { |q| FilingIndex.for(y, q) }
      end
      new(all)
    end

    def summary
      form_counts = group_by_form.transform_values(&:length)
      date_range_str = if @entries.any?
                         dates = @entries.map(&:filing_date)
                         "#{dates.min} - #{dates.max}"
                       else
                         "N/A"
                       end

      {
        count: @entries.length,
        date_range: date_range_str,
        form_counts: form_counts
      }
    end
  end
end
