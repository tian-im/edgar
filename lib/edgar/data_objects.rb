# frozen_string_literal: true

module Edgar
  module DataObjects
    class Base
      attr_reader :filing

      def initialize(filing)
        @filing = filing
      end

      def form_type
        @filing.form
      end

      def company_name
        @filing.company
      end

      def filing_date
        @filing.filing_date
      end

      def accession_number
        @filing.accession_number
      end

      def to_s
        "#<#{self.class.name.split('::').last} #{form_type} #{company_name}>"
      end
    end

    class TenK < Base
      def items
        @filing.sections
      end

      def business
        items["1"]
      end

      def risk_factors
        items["1A"]
      end

      def financial_statements
        items["8"]
      end

      def exhibits
        @filing.exhibits
      end
    end

    class TenQ < Base
      def items
        @filing.sections
      end

      def financial_statements
        items["1"]
      end

      def legal_proceedings
        items["1"]
      end
    end

    class Form4 < Base
      def transactions
        @filing.xbrl&.financial_concepts || []
      end

      def issuer_cik
        @filing.cik
      end
    end

    class Form8K < Base
      def items
        @filing.sections
      end

      def exhibit_list
        @filing.exhibits
      end
    end

    class Schedule13D < Base
      def beneficial_owner
        @filing.header.filers.first
      end
    end

    class Schedule13G < Base
      def beneficial_owner
        @filing.header.filers.first
      end
    end

    class FormNport < Base
    end

    class Form13F < Base
    end

    class FilingSummary < Base
    end

    FORM_MAP = {
      "10-K" => TenK,
      "10-K/A" => TenK,
      "10-Q" => TenQ,
      "10-Q/A" => TenQ,
      "4" => Form4,
      "4/A" => Form4,
      "8-K" => Form8K,
      "8-K/A" => Form8K,
      "SC 13D" => Schedule13D,
      "SC 13D/A" => Schedule13D,
      "SC 13G" => Schedule13G,
      "SC 13G/A" => Schedule13G,
      "NPORT-P" => FormNport,
      "NPORT-P/A" => FormNport,
      "13F-HR" => Form13F,
      "13F-HR/A" => Form13F
    }.freeze

    def self.for(filing)
      klass = FORM_MAP[filing.form] || Base
      klass.new(filing)
    end
  end
end
