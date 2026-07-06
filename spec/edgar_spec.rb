# frozen_string_literal: true

RSpec.describe Edgar do
  describe ".http_client" do
    it "returns an HTTPClient singleton" do
      expect(Edgar.http_client).to be_a(Edgar::HTTPClient)
    end

    it "memoizes the client" do
      expect(Edgar.http_client).to equal(Edgar.http_client)
    end
  end

  describe ".http_client=" do
    it "allows setting a custom client" do
      custom = double("client")
      Edgar.http_client = custom
      expect(Edgar.http_client).to eq(custom)
    end
  end

  describe ".reset!" do
    it "clears the cached http_client" do
      original = Edgar.http_client
      Edgar.reset!
      expect(Edgar.http_client).not_to equal(original)
    end
  end

  describe ".Company" do
    before { stub_tickers }

    it "looks up by ticker string" do
      company = Edgar.Company("AAPL")
      expect(company).to be_a(Edgar::Company)
      expect(company.cik).to eq(320_193)
      expect(company.ticker).to eq("AAPL")
    end

    it "looks up by CIK integer" do
      company = Edgar.Company(320_193)
      expect(company).to be_a(Edgar::Company)
      expect(company.cik).to eq(320_193)
    end

    it "looks up by CIK string" do
      company = Edgar.Company("320193")
      expect(company).to be_a(Edgar::Company)
      expect(company.cik).to eq(320_193)
    end
  end

  describe ".get_filings" do
    it "delegates to Filings.from_quarter" do
      entries = [Edgar::FilingIndex::IndexEntry.new(form: "10-K", company: "Test", cik: 1, filing_date: "2024-01-01",
                                                    accession_number: "1")]
      allow(Edgar::FilingIndex).to receive(:for).and_return(entries)
      filings = Edgar.get_filings(2024, 1)
      expect(filings).to be_a(Edgar::Filings)
      expect(filings.length).to eq(1)
    end
  end

  describe ".get_entity" do
    it "returns an Entity with the given CIK" do
      entity = Edgar.get_entity(320_193)
      expect(entity).to be_a(Edgar::Entity)
      expect(entity.cik).to eq(320_193)
    end
  end

  describe ".version" do
    it "returns the VERSION constant" do
      expect(Edgar.version).to eq("0.1.0")
    end
  end

  describe ".configure" do
    it "yields self for configuration" do
      yielded = nil
      Edgar.configure { |c| yielded = c }
      expect(yielded).to eq(Edgar)
    end
  end

  describe ".find_company" do
    before do
      Edgar::Company.clear_search_cache!
      stub_sec_json(Edgar::Config.tickers_url, {
                      "0" => { "cik_str" => 320_193, "ticker" => "AAPL", "title" => "Apple Inc." }
                    })
    end

    it "delegates to Company.search" do
      results = Edgar.find_company("Apple")
      expect(results).to be_an(Array)
      expect(results.first[:ticker]).to eq("AAPL")
    end
  end
end
