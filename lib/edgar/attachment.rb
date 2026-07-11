# frozen_string_literal: true

module Edgar
  # Represents a single file attachment within an SEC filing.
  class Attachment
    EXHIBIT_DESCRIPTIONS = {
      "10-K" => "Annual Report",
      "10-Q" => "Quarterly Report",
      "8-K" => "Current Report",
      "EX-10" => "Material Contract",
      "EX-21" => "Subsidiaries",
      "EX-23" => "Consent of Expert",
      "EX-31" => "Certification",
      "EX-32" => "Certification"
    }.freeze

    attr_reader :sequence_number, :description, :document, :ixbrl, :path,
                :document_type, :size, :sgml_document, :purpose, :url

    def initialize(sequence_number:, description: nil, document: nil, ixbrl: false,
                   path: nil, document_type: nil, size: nil, sgml_document: nil,
                   purpose: nil, url: nil)
      @sequence_number = sequence_number
      @description = description
      @document = document
      @ixbrl = ixbrl
      @path = path
      @document_type = document_type
      @size = size
      @sgml_document = sgml_document
      @purpose = purpose
      @url = url
    end

    def display_description
      EXHIBIT_DESCRIPTIONS[@document_type] || @description
    end

    def extension
      return "" unless @document

      File.extname(@document).downcase
    end

    def text?
      extension == ".txt" || document_type&.include?("TEXT")
    end

    def xml?
      [".xml", ".xsl"].include?(extension)
    end

    def html?
      [".htm", ".html"].include?(extension)
    end

    def binary?
      !text? && !xml? && !html?
    end

    def empty?
      @size.nil? || @size.to_i.zero?
    end

    def to_s
      "#<Attachment seq=#{@sequence_number} type=#{@document_type} desc='#{@description}'>"
    end
  end
end
