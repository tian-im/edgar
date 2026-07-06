# frozen_string_literal: true

require "nokogiri"

module Edgar
  # Parses the SEC filing HTML index page listing document attachments.
  class FilingHomepage
    attr_reader :url, :soup, :attachments

    def initialize(url, soup = nil)
      @url = url
      @soup = soup || fetch_soup
      @attachments = parse_attachments
    end

    def self.empty
      new("", Nokogiri::HTML(""))
    end

    def documents
      @attachments.select { |a| a.html? || a.text? }
    end

    def datafiles
      @attachments.select(&:xml?)
    end

    def primary_documents
      @attachments.primary_documents
    end

    def primary_html_document
      @attachments.primary_html_document
    end

    def primary_xml_document
      @attachments.primary_xml_document
    end

    def xbrl_document
      @attachments.xbrl_document
    end

    def period_of_report
      text = @soup.text
      match = text.match(/Period of Report\s*:\s*(\S+)/i)
      match ? match[1] : nil
    end

    def filers
      @soup.css("div.filer, .companyInfo, .mailer").map do |el|
        { name: el.text.strip }
      end
    end

    def to_s
      "#<FilingHomepage #{@url}>"
    end

    private

    def fetch_soup
      return Nokogiri::HTML("") if @url.empty?

      html = Edgar.http_client.download_text(@url)
      Nokogiri::HTML(html)
    rescue StandardError => e
      warn "Failed to fetch homepage: #{e.message}"
      Nokogiri::HTML("")
    end

    def parse_attachments
      result = []
      rows = @soup.css("table.tableFile tr")

      rows.each do |row|
        cells = row.css("td")
        next if cells.length < 4 || cells[0]["class"] == "header"

        seq_text = cells[0]&.text&.strip
        next if seq_text.nil? || seq_text.empty?
        next if seq_text == "Seq"

        link = row.at_css("a")
        next unless link

        href = link["href"].to_s.strip
        next if href.empty?

        full_url = if href.start_with?("/")
                     "https://www.sec.gov#{href}"
                   elsif href.start_with?("http")
                     href
                   else
                     URI.join(@url, href).to_s
                   end

        seq = seq_text.to_i
        description = cells[1]&.text&.strip
        doc_name = link.text.strip
        doc_type = cells[3]&.text&.strip
        size_text = cells[4]&.text&.strip
        size = size_text&.gsub(/[^0-9.]/, "")

        result << Attachment.new(
          sequence_number: seq,
          description: description,
          document: doc_name.empty? ? href.split("/").last : doc_name,
          document_type: doc_type,
          size: size,
          url: full_url
        )
      end

      Attachments.new(result)
    end
  end
end
