# frozen_string_literal: true

module Edgar
  # A single SEC filing: form type, date, text, attachments, and XBRL data.
  class Filing
    attr_reader :cik, :company, :form, :filing_date, :accession_number

    def initialize(cik:, company:, form:, filing_date:, accession_number:)
      @cik = cik.to_i
      @company = company
      @form = form
      @filing_date = filing_date.is_a?(Date) ? filing_date : Date.parse(filing_date.to_s)
      @accession_number = accession_number
      @sgml = nil
      @homepage_soup = nil
    end

    def all_ciks
      [@cik]
    end

    def multi_entity?
      all_ciks.length > 1
    end

    def filing_url
      primary = homepage.primary_html_document
      return primary.url if primary

      text_url
    end

    def homepage_url
      Config.filing_homepage_url(@cik, @accession_number)
    end

    def text_url
      Config.filing_text_url(@cik, @accession_number)
    end

    def base_dir
      no_dashes = @accession_number.delete("-")
      "#{Config::SEC_ARCHIVE_URL}/data/#{@cik}/#{no_dashes}"
    end

    def header
      @header ||= FilingHeader.new(sgml)
    end

    def period_of_report
      header.period_of_report
    end

    def sgml
      @sgml ||= fetch_sgml
    end

    def homepage
      @homepage ||= fetch_homepage
    end

    def html
      doc = homepage.primary_html_document
      doc ? download_attachment(doc) : ""
    end

    def xml
      doc = homepage.primary_xml_document
      doc ? download_attachment(doc) : ""
    end

    def text
      sgml_text = sgml_raw_text
      return sgml_text if sgml_text

      download_text_file
    end

    def attachments
      homepage.attachments
    end

    def exhibits
      attachments.exhibits
    end

    def reports
      attachments.reports
    end

    def statements
      attachments.statements
    end

    def xbrl
      doc = homepage.xbrl_document
      return nil unless doc

      content = download_attachment(doc)
      XBRL::XBRL.new(content)
    end

    def section_markers
      @section_markers ||= Edgar::FilingSections.extract_sections(sgml)
    end

    def sections
      Edgar::FilingSections.find_sections(sgml, form_type: @form)
    end

    def obj
      DataObjects.for(self)
    end

    def accession_no
      @accession_number
    end

    def markdown
      text = sgml
      return "" if text.empty?

      text
        .gsub(/<[^>]+>/, "")
        .gsub(/&[a-zA-Z]+;/, " ")
        .gsub(/\n{3,}/, "\n\n")
        .strip
    end

    def to_s
      "#<Filing #{@form} #{@company} #{@filing_date} #{@accession_number}>"
    end

    private

    def fetch_sgml
      text = download_text_file
      return "" unless text

      text
    end

    def sgml_raw_text
      Edgar.http_client.download_text(text_url)
    rescue StandardError
      nil
    end

    def download_text_file
      Edgar.http_client.download_text(text_url)
    rescue StandardError => e
      warn "Failed to download filing text: #{e.message}"
      ""
    end

    def fetch_homepage
      FilingHomepage.new(homepage_url)
    rescue StandardError => e
      warn "Failed to fetch filing homepage: #{e.message}"
      FilingHomepage.empty
    end

    def download_attachment(attachment)
      Edgar.http_client.download_text(attachment.url)
    rescue StandardError => e
      warn "Failed to download attachment: #{e.message}"
      ""
    end
  end
end
