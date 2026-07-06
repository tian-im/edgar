# frozen_string_literal: true

module Edgar
  # Form-type dispatching: maps filing forms to specialized data objects.
  module DataObjects
    # Base class for form-specific data wrappers.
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

    # Wraps a 10-K annual filing with section accessors.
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

    # Wraps a 10-Q quarterly filing with section accessors.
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

    # Wraps a Form 4 insider trading filing.
    class Form4 < Base
      def transactions
        @filing.xbrl&.financial_concepts || []
      end

      def issuer_cik
        @filing.cik
      end
    end

    # Wraps an 8-K current report filing.
    class Form8K < Base
      def items
        @filing.sections
      end

      def exhibit_list
        @filing.exhibits
      end
    end

    # Wraps a Schedule 13D beneficial ownership filing.
    class Schedule13D < Base
      def beneficial_owner
        @filing.header.filers.first
      end
    end

    # Wraps a Schedule 13G beneficial ownership filing.
    class Schedule13G < Base
      def beneficial_owner
        @filing.header.filers.first
      end
    end

    # Wraps an NPORT-P portfolio holding filing.
    class FormNport < Base
    end

    # Wraps a Form 13F institutional holdings filing.
    class Form13F < Base
    end

    # Wraps a filing summary report.
    class FilingSummary < Base
    end

    # Wraps a Form 3 initial insider ownership filing.
    class Form3 < Base
      def issuer_cik
        @filing.cik
      end
    end

    # Wraps a Form 5 annual insider ownership filing.
    class Form5 < Base
      def issuer_cik
        @filing.cik
      end
    end

    # Wraps a proxy statement (DEF 14A, etc.).
    class ProxyStatement < Base
      def items
        @filing.sections
      end

      def proposals
        items
      end
    end

    # Wraps an S-1 IPO registration filing.
    class S1 < Base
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
    end

    # Wraps a Form 20-F foreign filer annual report.
    class Form20F < Base
      def items
        @filing.sections
      end
    end

    # Wraps a Form 6-K foreign filer current report.
    class Form6K < Base
      def items
        @filing.sections
      end
    end

    # Wraps an N-CSR fund annual report.
    class FormNCSR < Base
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
      "13F-HR/A" => Form13F,
      "3" => Form3,
      "3/A" => Form3,
      "5" => Form5,
      "5/A" => Form5,
      "DEF 14A" => ProxyStatement,
      "DEFA 14A" => ProxyStatement,
      "DEFM 14A" => ProxyStatement,
      "DEFC 14A" => ProxyStatement,
      "PRE 14A" => ProxyStatement,
      "PREC 14A" => ProxyStatement,
      "S-1" => S1,
      "S-1/A" => S1,
      "20-F" => Form20F,
      "20-F/A" => Form20F,
      "6-K" => Form6K,
      "6-K/A" => Form6K,
      "N-CSR" => FormNCSR,
      "N-CSRS" => FormNCSR
    }.freeze

    def self.for(filing)
      klass = FORM_MAP[filing.form] || Base
      klass.new(filing)
    end
  end
end
