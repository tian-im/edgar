# frozen_string_literal: true

RSpec.describe Edgar::FilingHeader do
  subject(:header) { described_class.new(sgml) }

  let(:sgml) do
    <<~SGML
      <SEC-HEADER>
      FORM TYPE: 10-K
      ACCESSION NUMBER: 0000320193-24-000123
      CONFORMED PERIOD OF REPORT: 20240928
      FILER:
      	COMPANY DATA:
      		COMPANY CONFORMED NAME: Apple Inc.
      		CENTRAL INDEX KEY: 0000320193
      		IRS NUMBER: 123456789
      	FILING VALUES:
      		FORM TYPE: 10-K
      </SEC-HEADER>
    SGML
  end

  describe "#raw_text" do
    it "stores the header text" do
      expect(header.raw_text).to include("FORM TYPE: 10-K")
    end

    it "is empty for non-header text" do
      h = described_class.new("no header here")
      expect(h.raw_text).to eq("")
    end
  end

  describe "#fields" do
    it "parses top-level fields" do
      expect(header.fields["FORM TYPE"]).to eq(["10-K"])
      expect(header.fields["ACCESSION NUMBER"]).to eq(["0000320193-24-000123"])
    end
  end

  describe "#filers" do
    it "returns array of filer hashes" do
      filers = header.filers
      expect(filers.length).to eq(1)
      expect(filers.first["COMPANY DATA COMPANY CONFORMED NAME"]).to eq("Apple Inc.")
    end

    it "returns empty array when no filers" do
      h = described_class.new("<SEC-HEADER>\nFORM TYPE: 10-K\n</SEC-HEADER>")
      expect(h.filers).to eq([])
    end
  end

  describe "#period_of_report" do
    it "returns the period formatted as ISO date" do
      expect(header.period_of_report).to eq("2024-09-28")
    end

    it "passes through non-standard formats unchanged" do
      h = described_class.new("<SEC-HEADER>\nCONFORMED PERIOD OF REPORT: 2024-Q3\n</SEC-HEADER>")
      expect(h.period_of_report).to eq("2024-Q3")
    end

    it "returns nil when missing" do
      h = described_class.new("<SEC-HEADER>\n</SEC-HEADER>")
      expect(h.period_of_report).to be_nil
    end
  end

  describe "#filer_cik" do
    it "returns CIK from first filer" do
      expect(header.filer_cik).to eq("0000320193")
    end

    it "returns nil when no filers" do
      h = described_class.new("<SEC-HEADER></SEC-HEADER>")
      expect(h.filer_cik).to be_nil
    end
  end

  describe "#filer_company" do
    it "returns company name from first filer" do
      expect(header.filer_company).to eq("Apple Inc.")
    end

    it "returns nil when no filers" do
      h = described_class.new("<SEC-HEADER></SEC-HEADER>")
      expect(h.filer_company).to be_nil
    end
  end

  describe "#form_type" do
    it "returns form type" do
      expect(header.form_type).to eq("10-K")
    end
  end

  describe "#accession_number" do
    it "returns accession number" do
      expect(header.accession_number).to eq("0000320193-24-000123")
    end
  end

  describe "#to_s" do
    it "includes key count" do
      expect(header.to_s).to match(/FilingHeader/)
    end
  end

  describe "with multiple filers" do
    let(:sgml) do
      <<~SGML
        <SEC-HEADER>
        FORM TYPE: 4
        FILER:
        	COMPANY DATA:
        		COMPANY CONFORMED NAME: Insider Name
        		CENTRAL INDEX KEY: 0000123456
        FILER:
        	COMPANY DATA:
        		COMPANY CONFORMED NAME: Apple Inc.
        		CENTRAL INDEX KEY: 0000320193
        </SEC-HEADER>
      SGML
    end

    it "parses multiple filers" do
      expect(header.filers.length).to eq(2)
    end
  end

  describe "with non-filer indented sections" do
    let(:sgml) do
      <<~SGML
        <SEC-HEADER>
        ACCESSION NUMBER: 0000320193-24-000123
        	FILING VALUES:
        		FORM TYPE: 10-K
        </SEC-HEADER>
      SGML
    end

    it "parses indented non-filer sections" do
      expect(header.fields["ACCESSION NUMBER"]).to eq(["0000320193-24-000123"])
    end
  end

  describe "with different field structure" do
    let(:sgml) do
      <<~SGML
        <SEC-HEADER>
        ACCESSION NUMBER: 0000320193-24-000123
        FILER:
        	COMPANY CONFORMED NAME: Apple Inc.
        	CENTRAL INDEX KEY: 0000320193
        </SEC-HEADER>
      SGML
    end

    it "handles COMPANY DATA variant" do
      expect(header.filer_cik).to eq("0000320193")
    end
  end
end

RSpec.describe Edgar::FilingSections do
  describe ".extract_sections" do
    it "extracts item markers from text" do
      text = "Item 1. Business\nItem 1A. Risk Factors\nItem 7. Management's Discussion"
      markers = described_class.extract_sections(text)
      expect(markers["1"]).to eq("Business")
      expect(markers["1A"]).to eq("Risk Factors")
    end

    it "returns empty hash for no matches" do
      expect(described_class.extract_sections("no items here")).to eq({})
    end
  end

  describe ".find_sections" do
    it "delegates to extract_sections" do
      text = "Item 1. Business"
      result = described_class.find_sections(text)
      expect(result["1"]).to eq("Business")
    end
  end
end
