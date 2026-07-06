# frozen_string_literal: true

module Edgar
  # Parses the <SEC-HEADER> section of an SEC filing text.
  class FilingHeader
    attr_reader :raw_text, :fields

    def initialize(sgml_text)
      @raw_text = ""
      @fields = {}

      parse_header(sgml_text.to_s)
    end

    def filers
      @fields["FILER"] || []
    end

    def period_of_report
      @fields["CONFORMED PERIOD OF REPORT"]&.first
    end

    def filer_cik
      filers.first["COMPANY DATA CENTRAL INDEX KEY"] || filers.first["CENTRAL INDEX KEY"] if filers.any?
    end

    def filer_company
      filers.first["COMPANY DATA COMPANY CONFORMED NAME"] || filers.first["COMPANY CONFORMED NAME"] if filers.any?
    end

    def form_type
      @fields["FORM TYPE"]&.first || @fields["CONFORMED SUBMISSION TYPE"]&.first
    end

    def accession_number
      @fields["ACCESSION NUMBER"]&.first
    end

    def to_s
      "#<FilingHeader #{@fields.keys.length} keys>"
    end

    private

    # rubocop:disable Metrics/AbcSize, Metrics/CyclomaticComplexity, Metrics/PerceivedComplexity
    def parse_header(text)
      header_match = text.match(%r{<SEC-HEADER>(.*?)</SEC-HEADER>}m)
      return unless header_match

      @raw_text = header_match[1]

      filer_data = nil
      filer_section = nil

      @raw_text.each_line do |line|
        strip = line.strip
        next if strip.empty?

        indent = line[/\A[ \t]*/].length
        tab_count = line[/\A\t*/].length

        if indent.zero?
          if filer_data
            @fields["FILER"] ||= []
            @fields["FILER"] << filer_data
            filer_data = nil
            filer_section = nil
          end

          if ["FILER:", "FILER"].include?(strip)
            filer_data = {}
            filer_section = nil
            next if strip.end_with?(":")
          end

          if strip.include?(":")
            k, v = strip.split(":", 2).map(&:strip)
            k = k.strip.gsub(/\s+/, " ") if k
            @fields[k] ||= [] if k && !k.empty?
            @fields[k] << v if k && v && !k.empty?
          end
        elsif tab_count >= 1 || indent >= 1
          if filer_data
            if strip.end_with?(":") && !strip.start_with?("-")
              filer_section = strip.sub(/:+\z/, "").strip
            elsif strip.include?(":")
              k, v = strip.split(":", 2).map(&:strip)
              key = filer_section ? "#{filer_section} #{k}" : k # rubocop:disable Metrics/BlockNesting
              filer_data[key] = v if k && v && !k.empty?
            end
          elsif strip.include?(":") && strip.end_with?(":")
            filer_section = strip.sub(/:+\z/, "").strip
          end
        end
      end

      return unless filer_data&.any?

      @fields["FILER"] ||= []
      @fields["FILER"] << filer_data
    end
    # rubocop:enable Metrics/AbcSize, Metrics/CyclomaticComplexity, Metrics/PerceivedComplexity
  end

  # Extracts section markers (Item 1, Item 1A, etc.) from filing text.
  class FilingSections
    SECTION_MARKERS = {
      "1" => "Business",
      "1A" => "Risk Factors",
      "1B" => "Unresolved Staff Comments",
      "2" => "Properties",
      "3" => "Legal Proceedings",
      "4" => "Mine Safety Disclosures",
      "5" => "Market for Registrant's Common Equity",
      "6" => "Selected Financial Data",
      "7" => "Management's Discussion and Analysis",
      "7A" => "Quantitative and Qualitative Disclosures About Market Risk",
      "8" => "Financial Statements and Supplementary Data",
      "9" => "Changes in and Disagreements with Accountants",
      "9A" => "Controls and Procedures",
      "9B" => "Other Information",
      "10" => "Directors and Executive Officers",
      "11" => "Executive Compensation",
      "12" => "Security Ownership of Certain Beneficial Owners",
      "13" => "Certain Relationships and Related Transactions",
      "14" => "Principal Accountant Fees and Services",
      "15" => "Exhibits and Financial Statement Schedules"
    }.freeze

    def self.extract_sections(sgml_text)
      markers = {}
      sgml_text.to_s.each_line do |line|
        next unless line.strip =~ /^Item\s+(\d+[A-Za-z]?)\.?\s+(.+)/i

        markers[::Regexp.last_match(1)] = ::Regexp.last_match(2).strip
      end
      markers
    end

    def self.find_sections(sgml_text, form_type: nil) # rubocop:disable Lint/UnusedMethodArgument
      extract_sections(sgml_text)
    end
  end
end
