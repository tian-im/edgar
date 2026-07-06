RSpec.describe Edgar::Company do
  before { stub_submissions }

  describe ".lookup_cik" do
    it "looks up CIK by ticker from SEC" do
      stub_tickers
      cik = described_class.lookup_cik("AAPL")
      expect(cik).to eq(320_193)
    end

    it "returns nil for unknown ticker" do
      stub_sec_json(Edgar::Config.tickers_url, {})
      cik = described_class.lookup_cik("UNKNOWN")
      expect(cik).to be_nil
    end
  end

  describe "#initialize" do
    it "looks up CIK from ticker" do
      stub_tickers
      company = described_class.new(ticker: "AAPL")
      expect(company.cik).to eq(320_193)
      expect(company.ticker).to eq("AAPL")
    end

    it "accepts explicit CIK" do
      company = described_class.new(cik: 320_193)
      expect(company.cik).to eq(320_193)
      expect(company.ticker).to be_nil
    end

    it "upcases ticker" do
      stub_tickers
      company = described_class.new(ticker: "aapl")
      expect(company.ticker).to eq("AAPL")
    end
  end

  describe "#tickers" do
    it "delegates to data" do
      stub_tickers
      company = described_class.new(ticker: "AAPL")
      expect(company.tickers).to eq(["AAPL"])
    end
  end

  describe "#get_ticker" do
    it "returns first ticker" do
      stub_tickers
      company = described_class.new(ticker: "AAPL")
      expect(company.get_ticker).to eq("AAPL")
    end
  end

  describe "#get_exchanges" do
    it "delegates to data" do
      stub_tickers
      company = described_class.new(ticker: "AAPL")
      expect(company.get_exchanges).to eq(["Nasdaq"])
    end
  end

  describe "#sic" do
    it "delegates to data" do
      stub_tickers
      company = described_class.new(ticker: "AAPL")
      expect(company.sic).to eq(3571)
    end
  end

  describe "#industry" do
    it "returns SIC description" do
      stub_tickers
      company = described_class.new(ticker: "AAPL")
      expect(company.industry).to eq("Electronic Computers")
    end
  end

  describe "#fiscal_year_end" do
    it "delegates to data" do
      stub_tickers
      company = described_class.new(ticker: "AAPL")
      expect(company.fiscal_year_end).to eq("0930")
    end
  end

  describe "#facts" do
    it "returns an EntityFacts instance" do
      stub_tickers
      company = described_class.new(ticker: "AAPL")
      stub_sec_json(Edgar::Config.company_facts_url(320_193), {})
      expect(company.facts).to be_a(Edgar::EntityFacts)
    end
  end

  describe "#get_financials" do
    it "returns income statement when facts available" do
      stub_tickers
      company = described_class.new(ticker: "AAPL")
      stub_sec_json(Edgar::Config.company_facts_url(320_193), {
                      "facts" => { "us-gaap" => { "Revenues" => { "label" => "Revenues", "units" => { "USD" => [{ "end" => "2024-09-28", "val" => 391_035_000_000 }] } } } }
                    })
      result = company.get_financials
      expect(result).to have_key("Revenues")
    end
  end

  describe "#latest_tenk" do
    it "returns latest 10-K filing" do
      stub_tickers
      company = described_class.new(ticker: "AAPL")
      entry = build_filing(form: "10-K", accession_number: "1", filing_date: Date.new(Time.now.year - 1, 9, 28))
      allow(company).to receive(:get_filings).and_return(Edgar::Filings.new([entry]))
      filing = company.latest_tenk
      expect(filing).to be_a(Edgar::Filing)
      expect(filing.form).to eq("10-K")
    end
  end

  describe "#latest_tenq" do
    it "returns latest 10-Q filing" do
      stub_tickers
      company = described_class.new(ticker: "AAPL")
      entry = build_filing(form: "10-Q", accession_number: "2", filing_date: Date.new(Time.now.year, 6, 29))
      allow(company).to receive(:get_filings).and_return(Edgar::Filings.new([entry]))
      filing = company.latest_tenq
      expect(filing).to be_a(Edgar::Filing)
      expect(filing.form).to eq("10-Q")
    end
  end

  describe "#to_s" do
    it "formats with ticker and CIK" do
      stub_tickers
      company = described_class.new(ticker: "AAPL")
      expect(company.to_s).to eq("#<Company AAPL (320193)>")
    end
  end
end
