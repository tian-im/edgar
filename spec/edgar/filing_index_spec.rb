# frozen_string_literal: true

RSpec.describe Edgar::FilingIndex do
  subject(:index) { described_class.new(2024, 1) }

  let(:index_content) do
    <<~INDEX
      CIK|Company Name|Form Type|Date|Filename
      ----------------------------------------------------------------------
      Apple Inc.  10-K  320193  2024-01-15  edgar/data/320193/0000320193-24-000001.txt
      Microsoft Corp  10-Q  789019  2024-02-20  edgar/data/789019/0000891019-24-000002.txt
    INDEX
  end

  describe "#entries" do
    it "parses the index file" do
      stub_sec_gzip(Edgar::Config.full_index_url(2024, 1, "company"), index_content)

      entries = index.entries
      expect(entries.length).to eq(2)
      expect(entries.first.form).to eq("10-K")
      expect(entries.first.company).to eq("Apple Inc.")
      expect(entries.first.cik).to eq(320_193)
      expect(entries.first.filing_date).to eq("2024-01-15")
      expect(entries.first.accession_number).to eq("0000320193-24-000001")
    end

    it "handles download errors gracefully" do
      stub_request(:get, Edgar::Config.full_index_url(2024, 1, "company")).to_return(status: 500)
      entries = index.entries
      expect(entries).to eq([])
    end

    it "skips header lines" do
      content = "header\n-----\nApple Inc.  10-K  320193  2024-01-15  edgar/data/320193/1.txt\n"
      stub_sec_gzip(Edgar::Config.full_index_url(2024, 1, "company"), content)
      expect(index.entries.length).to eq(1)
    end

    it "skips empty lines" do
      content = "-----\n\nApple Inc.  10-K  320193  2024-01-15  edgar/data/320193/1.txt\n"
      stub_sec_gzip(Edgar::Config.full_index_url(2024, 1, "company"), content)
      expect(index.entries.length).to eq(1)
    end

    it "skips unparseable lines" do
      content = "-----\nbad line\nApple Inc.  10-K  320193  2024-01-15  edgar/data/320193/1.txt\n"
      stub_sec_gzip(Edgar::Config.full_index_url(2024, 1, "company"), content)
      expect(index.entries.length).to eq(1)
    end
  end

  describe ".for" do
    it "convenience method returns entries" do
      stub_sec_gzip(Edgar::Config.full_index_url(2024, 1, "company"), index_content)
      entries = described_class.for(2024, 1)
      expect(entries.length).to eq(2)
    end

    it "accepts type parameter" do
      stub_sec_gzip(Edgar::Config.full_index_url(2024, 1, "form"), index_content)
      entries = described_class.for(2024, 1, type: "form")
      expect(entries.length).to eq(2)
    end
  end

  describe "IndexEntry" do
    it "is a Struct with keyword_init" do
      entry = Edgar::FilingIndex::IndexEntry.new(form: "10-K", company: "Test", cik: 1, filing_date: "2024-01-01",
                                                 accession_number: "1")
      expect(entry.form).to eq("10-K")
    end
  end
end
