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
      raw = @fields["CONFORMED PERIOD OF REPORT"]&.first
      return nil unless raw

      # Format YYYYMMDD as YYYY-MM-DD (ISO 8601)
      if raw.match?(/\A\d{8}\z/)
        "#{raw[0..3]}-#{raw[4..5]}-#{raw[6..7]}"
      else
        raw
      end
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
          filer_data, filer_section = finish_filer(filer_data, filer_section)
          filer_data, filer_section = parse_top_level(line, strip, filer_data)
        elsif tab_count >= 1 || indent >= 1
          filer_data, filer_section = parse_indented(strip, filer_data, filer_section)
        end
      end

      return unless filer_data&.any?

      @fields["FILER"] ||= []
      @fields["FILER"] << filer_data
    end

    def finish_filer(filer_data, _filer_section)
      return [nil, nil] unless filer_data

      @fields["FILER"] ||= []
      @fields["FILER"] << filer_data
      [nil, nil]
    end

    def parse_top_level(_line, strip, filer_data)
      if ["FILER:", "FILER"].include?(strip)
        filer_data = {}
        filer_section = nil
        return [filer_data, filer_section] if strip.end_with?(":")
      end

      return [filer_data, nil] unless strip.include?(":")

      k, v = strip.split(":", 2).map(&:strip)
      k = k.strip.gsub(/\s+/, " ") if k
      if k && !k.empty?
        @fields[k] ||= []
        @fields[k] << v if v && !v.empty?
      end
      [filer_data, nil]
    end

    def parse_indented(strip, filer_data, filer_section)
      if filer_data
        if strip.end_with?(":") && !strip.start_with?("-")
          filer_section = strip.sub(/:+\z/, "").strip
        elsif strip.include?(":")
          k, v = strip.split(":", 2).map(&:strip)
          key = filer_section ? "#{filer_section} #{k}" : k
          filer_data[key] = v if k && v && !k.empty?
        end
      elsif strip.include?(":") && strip.end_with?(":")
        filer_section = strip.sub(/:+\z/, "").strip
      end
      [filer_data, filer_section]
    end
  end
end
