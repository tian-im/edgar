# frozen_string_literal: true

module Edgar
  # Enumerable collection of Filing objects with filter, sort, and summary.
  class Filings
    include Enumerable

    attr_reader :entries, :original_state, :per_page

    def initialize(entries = [], original_state: {}, page_index: 0, per_page: 100,
                   all_entries: nil)
      @page_index = page_index
      @per_page = per_page
      @all_entries = all_entries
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
      @all_entries ||= @entries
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
      selected = sorted.first(count)
      return selected.first if count == 1 && selected.length == 1

      Filings.new(selected, original_state: @original_state)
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

    def filter(form: nil, filing_date: nil, date: nil, cik: nil, ticker: nil,
               exchange: nil, company_name: nil,
               amendments: nil, date_start: nil, date_end: nil)
      filtered = @entries.select do |f|
        matches_filters?(f,
                         form: form, cik: cik, ticker: ticker, company_name: company_name,
                         exchange: exchange, filing_date: filing_date || date,
                         date_start: date_start, date_end: date_end,
                         amendments: amendments)
      end

      Filings.new(filtered, original_state: @original_state)
    end

    def find_by_company(company_name)
      filter(company_name: company_name)
    end

    def current_page
      @page_index + 1
    end

    def page(num = nil, per_page: nil)
      p = num || (@page_index + 1)
      pp = per_page || @per_page
      start_idx = (p - 1) * pp
      page_entries = @all_entries[start_idx, pp] || []
      Filings.new(page_entries, original_state: @original_state,
                                page_index: p - 1, per_page: pp,
                                all_entries: @all_entries)
    end

    def next_page
      next_start = (@page_index + 1) * @per_page
      return self if next_start >= @all_entries.length

      page(@page_index + 2)
    end

    def previous_page
      return self if @page_index.zero?

      page(@page_index)
    end

    def total_pages(per_page: nil)
      pp = per_page || @per_page
      pp.positive? ? (@all_entries.length.to_f / pp).ceil : 0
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

    def to_dict
      to_hashes
    end

    def date_range
      return nil if @entries.empty?

      dates = @entries.map(&:filing_date)
      { min: dates.min, max: dates.max }
    end

    def self.from_quarter(year, quarter, type: "company")
      entries = FilingIndex.for(year, quarter, type: type)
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

    private

    def matches_filters?(filing, form: nil, cik: nil, ticker: nil, company_name: nil,
                         exchange: nil, filing_date: nil,
                         date_start: nil, date_end: nil, amendments: nil)
      if form
        form_list = Array(form)
        # Match Python edgartools default behavior: include amendment (/A) variants
        # unless amendments are explicitly excluded.
        form_list = form_list.flat_map { |f| [f, "#{f}/A"] }.uniq unless amendments == false
        return false unless form_list.include?(filing.form)
      end
      return false if cik && filing.cik != cik.to_i
      return false if ticker && !filing.company&.downcase&.include?(ticker.downcase)
      return false if company_name && !filing.company&.downcase&.include?(company_name.downcase)
      return false if exchange && !exchange_match?(filing, exchange)
      return false if filing_date && parse_date(filing_date) != filing.filing_date
      return false if date_start && filing.filing_date < parse_date(date_start)
      return false if date_end && filing.filing_date > parse_date(date_end)
      return false if amendments == false && filing.form.to_s.end_with?("/A")

      true
    end

    def exchange_match?(filing, exchange)
      ex = Array(exchange).map(&:downcase)
      entity_exchanges = EntityData.new(cik: filing.cik).exchanges.map(&:downcase)
      (ex & entity_exchanges).any?
    end

    def parse_date(value)
      value.is_a?(Date) ? value : Date.parse(value.to_s)
    end
  end
end
