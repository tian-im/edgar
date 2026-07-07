# frozen_string_literal: true

module Edgar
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
