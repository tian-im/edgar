# frozen_string_literal: true

module Edgar
  # Parses SEC quarterly EDGAR index .gz files into index entries.
  class FilingIndex
    IndexEntry = Struct.new(:form, :company, :cik, :filing_date, :accession_number, keyword_init: true)

    attr_reader :year, :quarter, :type

    def initialize(year, quarter, type: "company")
      @year = year.to_i
      @quarter = quarter.to_i
      @type = type
    end

    def entries
      @entries ||= parse_index
    end

    def self.for(year, quarter, type: "company")
      new(year, quarter, type: type).entries
    end

    INDEX_LINE_RE = /\A(.+?)\s{2,}(\S{1,20})\s{2,}(\d{1,10})\s{2,}(\d{4}-\d{2}-\d{2})\s{2,}(\S+)\s*\z/

    private

    def parse_index
      url = Config.full_index_url(@year, @quarter, @type)
      content = download_and_decompress(url)
      parse_fixed_width(content)
    rescue StandardError => e
      warn "Failed to fetch index for #{@year}/Q#{@quarter} (#{@type}): #{e.message}"
      []
    end

    def download_and_decompress(url)
      Edgar.http_client.download_text(url)
    end

    def parse_fixed_width(content)
      text = content.encode("UTF-8", invalid: :replace, undef: :replace)
      lines = text.lines
      entries = []
      started = false

      lines.each do |line|
        if line.include?("----")
          started = true
          next
        end
        next unless started

        row = parse_index_row(line)
        next unless row

        entries << IndexEntry.new(row)
      end

      entries
    end

    def parse_index_row(line)
      line = line.sub(/\n\z/, "")
      return nil if line.strip.empty?

      m = line.match(INDEX_LINE_RE)
      return nil unless m

      company = m[1].strip
      form = m[2].strip
      cik = m[3].to_i
      filing_date = m[4].strip
      fname = m[5].strip

      accession_number = File.basename(fname, ".txt")

      {
        company: company,
        form: form,
        cik: cik,
        filing_date: filing_date,
        accession_number: accession_number
      }
    end
  end
end
