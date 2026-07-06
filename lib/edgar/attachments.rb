# frozen_string_literal: true

module Edgar
  # Enumerable collection of Attachment objects for a filing.
  class Attachments
    include Enumerable

    attr_reader :attachments

    def initialize(attachments = [])
      @attachments = attachments
    end

    def each(&block)
      @attachments.each(&block)
    end

    def [](index)
      @attachments[index]
    end

    def length
      @attachments.length
    end

    def exhibits
      select { |a| a.purpose&.downcase&.include?("exhibit") }
    end

    def reports
      select { |a| a.purpose&.downcase&.include?("report") }
    end

    def statements
      select { |a| a.purpose&.downcase&.include?("statement") }
    end

    def primary_documents
      sorted = sort_by(&:sequence_number)
      sorted.select { |a| a.sequence_number == sorted.first&.sequence_number }
    end

    def primary_html_document
      sorted = sort_by(&:sequence_number)
      sorted.find(&:html?)
    end

    def primary_xml_document
      find(&:xml?)
    end

    def xbrl_document
      find { |a| a.document_type == "EX-101.INS" || a.ixbrl }
    end

    def datafiles
      select(&:xml?)
    end

    def documents
      select { |a| a.html? || a.text? }
    end

    def to_s
      "#<Attachments count=#{@attachments.length}>"
    end
  end
end
