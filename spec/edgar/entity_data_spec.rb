# frozen_string_literal: true

RSpec.describe Edgar::EntityData do
  subject(:entity_data) { described_class.new(cik: 320_193) }

  before { stub_submissions }

  describe "#cik" do
    it "returns the CIK as integer" do
      expect(entity_data.cik).to eq(320_193)
    end
  end

  describe "#name" do
    it "returns the entity name" do
      expect(entity_data.name).to eq("Apple Inc.")
    end
  end

  describe "#tickers" do
    it "returns ticker array" do
      expect(entity_data.tickers).to eq(["AAPL"])
    end

    it "defaults to empty array when missing" do
      stub_sec_json(Edgar::Config.submissions_url(320_193), {})
      data = described_class.new(cik: 320_193)
      expect(data.tickers).to eq([])
    end
  end

  describe "#exchanges" do
    it "returns exchanges" do
      expect(entity_data.exchanges).to eq(["Nasdaq"])
    end

    it "defaults to empty array" do
      stub_sec_json(Edgar::Config.submissions_url(320_193), {})
      data = described_class.new(cik: 320_193)
      expect(data.exchanges).to eq([])
    end
  end

  describe "#sic" do
    it "returns SIC code" do
      expect(entity_data.sic).to eq(3571)
    end
  end

  describe "#sic_description" do
    it "returns SIC description" do
      expect(entity_data.sic_description).to eq("Electronic Computers")
    end
  end

  describe "#ein" do
    it "returns EIN" do
      expect(entity_data.ein).to eq("12-3456789")
    end
  end

  describe "#entity_type" do
    it "returns entity type" do
      expect(entity_data.entity_type).to eq("operating")
    end
  end

  describe "#fiscal_year_end" do
    it "returns fiscal year end" do
      expect(entity_data.fiscal_year_end).to eq("0930")
    end
  end

  describe "#phone" do
    it "returns phone" do
      expect(entity_data.phone).to eq("(123) 456-7890")
    end
  end

  describe "#website" do
    it "returns website" do
      expect(entity_data.website).to eq("https://apple.com")
    end
  end

  describe "#description" do
    it "returns description" do
      expect(entity_data.description).to eq("Consumer electronics")
    end
  end

  describe "#category" do
    it "returns category" do
      expect(entity_data.category).to eq("Large accelerated filer")
    end
  end

  describe "#state_of_incorporation" do
    it "returns state" do
      expect(entity_data.state_of_incorporation).to eq("CA")
    end
  end

  describe "#company?" do
    it "returns true for operating" do
      expect(entity_data.company?).to be true
    end
  end

  describe "#individual?" do
    it "returns false for operating" do
      expect(entity_data.individual?).to be false
    end
  end

  describe "#bdc?" do
    it "returns false for operating" do
      expect(entity_data.bdc?).to be false
    end
  end

  describe "#not_found?" do
    it "returns false for valid data" do
      expect(entity_data.not_found?).to be false
    end

    it "returns true when error key present" do
      stub_sec_json(Edgar::Config.submissions_url(320_193), { "error" => "not found" })
      data = described_class.new(cik: 320_193)
      expect(data.not_found?).to be true
    end
  end

  describe "#recent_filings" do
    it "returns recent filings hash" do
      filings = entity_data.recent_filings
      expect(filings["form"]).to include("10-K", "10-Q")
    end

    it "defaults to empty hash" do
      stub_sec_json(Edgar::Config.submissions_url(320_193), {})
      data = described_class.new(cik: 320_193)
      expect(data.recent_filings).to eq({})
    end
  end

  describe "#filing_count" do
    it "returns count of recent filings" do
      expect(entity_data.filing_count).to eq(2)
    end
  end

  describe "#all_filings" do
    it "returns recent filings when no files" do
      expect(entity_data.all_filings["form"]).to eq(%w[10-K 10-Q])
    end

    it "merges data from filings.files when present" do
      stub_sec_json(
        Edgar::Config.submissions_url(320_193),
        {
          "filings" => {
            "recent" => { "form" => %w[10-K 10-Q], "filingDate" => %w[2024-09-28 2024-08-01],
                          "accessionNumber" => %w[ACC1 ACC2] },
            "files" => [{ "name" => "CIK0000320193-submissions-001.json", "filingCount" => 2 }]
          }
        }
      )
      stub_sec_json(
        Edgar::Config.submissions_file_url(320_193, "CIK0000320193-submissions-001.json"),
        { "filings" => { "recent" => { "form" => %w[8-K 10-Q/A],
                                       "filingDate" => %w[2024-06-01 2024-05-01],
                                       "accessionNumber" => %w[ACC3 ACC4] } } }
      )
      data = described_class.new(cik: 320_193)
      expect(data.all_filings["form"]).to eq(%w[10-K 10-Q 8-K 10-Q/A])
    end

    it "handles new keys in filing page that dont exist in target" do
      stub_sec_json(
        Edgar::Config.submissions_url(320_193),
        {
          "filings" => {
            "recent" => { "form" => %w[10-K] },
            "files" => [{ "name" => "page2.json", "filingCount" => 1 }]
          }
        }
      )
      stub_sec_json(
        Edgar::Config.submissions_file_url(320_193, "page2.json"),
        { "filings" => { "recent" => { "primaryDocument" => %w[doc.htm] } } }
      )
      data = described_class.new(cik: 320_193)
      expect(data.all_filings["form"]).to eq(%w[10-K])
      expect(data.all_filings["primaryDocument"]).to eq(%w[doc.htm])
    end

    it "handles errors fetching files gracefully" do
      stub_sec_json(
        Edgar::Config.submissions_url(320_193),
        {
          "filings" => {
            "recent" => { "form" => %w[10-K], "filingDate" => %w[2024-09-28],
                          "accessionNumber" => %w[ACC1] },
            "files" => [{ "name" => "CIK0000320193-submissions-001.json", "filingCount" => 2 }]
          }
        }
      )
      stub_request(:get, Edgar::Config.submissions_file_url(320_193, "CIK0000320193-submissions-001.json"))
        .to_timeout
      data = described_class.new(cik: 320_193)
      expect(data.all_filings["form"]).to eq(%w[10-K])
    end
  end

  describe "#filings_files" do
    it "returns empty array when no files" do
      expect(entity_data.filings_files).to eq([])
    end

    it "returns files array from response" do
      stub_sec_json(
        Edgar::Config.submissions_url(320_193),
        { "filings" => { "files" => [{ "name" => "test.json", "filingCount" => 100 }] } }
      )
      data = described_class.new(cik: 320_193)
      expect(data.filings_files).to eq([{ "name" => "test.json", "filingCount" => 100 }])
    end
  end

  describe "#to_h" do
    it "returns raw data" do
      expect(entity_data.to_h).to be_a(Hash)
      expect(entity_data.to_h["name"]).to eq("Apple Inc.")
    end
  end

  describe "error handling" do
    it "returns error hash on fetch failure" do
      stub_request(:get, Edgar::Config.submissions_url(320_193)).to_timeout
      data = described_class.new(cik: 320_193)
      expect(data.not_found?).to be true
    end
  end
end

RSpec.describe Edgar::Address do
  subject(:address) do
    described_class.new({
                          "street1" => "1 Apple Park Way",
                          "street2" => "Building 1",
                          "city" => "Cupertino",
                          "stateOrCountry" => "CA",
                          "zipCode" => "95014",
                          "stateOrCountryDescription" => "California"
                        })
  end

  describe "#street1" do
    it { expect(address.street1).to eq("1 Apple Park Way") }
  end

  describe "#street2" do
    it { expect(address.street2).to eq("Building 1") }
  end

  describe "#city" do
    it { expect(address.city).to eq("Cupertino") }
  end

  describe "#state_or_country" do
    it { expect(address.state_or_country).to eq("CA") }
  end

  describe "#zipcode" do
    it { expect(address.zipcode).to eq("95014") }
  end

  describe "#state_or_country_desc" do
    it { expect(address.state_or_country_desc).to eq("California") }
  end

  describe "#to_s" do
    it "joins non-nil parts with comma" do
      expect(address.to_s).to eq("1 Apple Park Way, Building 1, Cupertino, CA, 95014")
    end

    it "handles nil street2" do
      addr = described_class.new({ "street1" => "1 Main St", "city" => "NYC", "stateOrCountry" => "NY",
                                   "zipCode" => "10001" })
      expect(addr.to_s).to eq("1 Main St, NYC, NY, 10001")
    end
  end
end
