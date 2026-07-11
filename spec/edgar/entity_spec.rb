# frozen_string_literal: true

RSpec.describe Edgar::Entity do
  subject(:entity) { described_class.new(cik: 320_193) }

  before { stub_submissions }

  describe "#initialize" do
    it "stores CIK as integer" do
      expect(entity.cik).to eq(320_193)
    end

    it "accepts optional name" do
      e = described_class.new(cik: 320_193, name: "Apple")
      expect(e.name).to eq("Apple")
    end
  end

  describe "#data" do
    it "returns EntityData" do
      expect(entity.data).to be_a(Edgar::EntityData)
    end

    it "memoizes" do
      expect(entity.data).to equal(entity.data)
    end
  end

  describe "#display_name" do
    it "returns the name from data" do
      expect(entity.display_name).to eq("Apple Inc.")
    end
  end

  describe "#company?" do
    it "returns true for operating entities" do
      expect(entity.company?).to be true
    end
  end

  describe "#individual?" do
    it "returns false for operating entities" do
      expect(entity.individual?).to be false
    end
  end

  describe "#not_found?" do
    it "returns false when data exists" do
      expect(entity.not_found?).to be false
    end
  end

  describe "#mailing_address" do
    it "returns an Address" do
      addr = entity.mailing_address
      expect(addr).to be_a(Edgar::Address)
      expect(addr.city).to eq("Cupertino")
    end
  end

  describe "#business_address" do
    it "returns an Address" do
      addr = entity.business_address
      expect(addr).to be_a(Edgar::Address)
      expect(addr.city).to eq("Cupertino")
    end
  end

  describe "#get_filings" do
    it "returns filings from submissions data without year/quarter" do
      filings = entity.get_filings
      expect(filings).to be_a(Edgar::Filings)
      expect(filings.length).to eq(2)
    end

    it "filters by form type" do
      entries = [
        Edgar::FilingIndex::IndexEntry.new(cik: 320_193, company: "Apple Inc.", form: "10-K", filing_date: "2024-09-28",
                                           accession_number: "1"),
        Edgar::FilingIndex::IndexEntry.new(cik: 320_193, company: "Apple Inc.", form: "10-Q", filing_date: "2024-06-29",
                                           accession_number: "2")
      ]
      allow(Edgar::FilingIndex).to receive(:for).and_return(entries)

      filings = entity.get_filings(year: 2024, quarter: 4, form: "10-K")
      expect(filings.length).to eq(1)
      expect(filings.first.form).to eq("10-K")
    end

    it "filters by accession_number" do
      entries = [
        Edgar::FilingIndex::IndexEntry.new(cik: 320_193, company: "Apple Inc.", form: "10-K", filing_date: "2024-09-28",
                                           accession_number: "1"),
        Edgar::FilingIndex::IndexEntry.new(cik: 320_193, company: "Apple Inc.", form: "10-Q", filing_date: "2024-06-29",
                                           accession_number: "2")
      ]
      allow(Edgar::FilingIndex).to receive(:for).and_return(entries)
      filings = entity.get_filings(year: 2024, quarter: 4, accession_number: "1")
      expect(filings.length).to eq(1)
      expect(filings.first.accession_number).to eq("1")
    end
  end

  describe "#to_s" do
    it "formats with CIK" do
      expect(entity.to_s).to eq("#<Entity 320193>")
    end
  end
end
