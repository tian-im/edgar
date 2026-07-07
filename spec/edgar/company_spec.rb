# frozen_string_literal: true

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

  describe "#primary_ticker" do
    it "returns first ticker" do
      stub_tickers
      company = described_class.new(ticker: "AAPL")
      expect(company.primary_ticker).to eq("AAPL")
    end
  end

  describe "#exchanges" do
    it "delegates to data" do
      stub_tickers
      company = described_class.new(ticker: "AAPL")
      expect(company.exchanges).to eq(["Nasdaq"])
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

  describe "#website" do
    it "delegates to data" do
      company = described_class.new(cik: 320_193)
      expect(company.website).to eq("https://apple.com")
    end
  end

  describe "#phone" do
    it "delegates to data" do
      company = described_class.new(cik: 320_193)
      expect(company.phone).to eq("(123) 456-7890")
    end
  end

  describe "#state_of_incorporation" do
    it "delegates to data" do
      company = described_class.new(cik: 320_193)
      expect(company.state_of_incorporation).to eq("CA")
    end
  end

  describe "#description" do
    it "delegates to data" do
      company = described_class.new(cik: 320_193)
      expect(company.description).to eq("Consumer electronics")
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

  describe "#financials" do
    it "returns Financials object when facts available" do
      stub_tickers
      company = described_class.new(ticker: "AAPL")
      stub_sec_json(Edgar::Config.company_facts_url(320_193), {
                      "facts" => { "us-gaap" => { "Revenues" => { "label" => "Revenues", "units" => { "USD" => [{ "end" => "2024-09-28", "val" => 391_035_000_000 }] } } } }
                    })
      result = company.financials
      expect(result).to be_a(Edgar::Financials)
      expect(result.available?).to be true
    end
  end

  describe "#get_ticker" do
    it "returns primary ticker" do
      stub_tickers
      company = described_class.new(ticker: "AAPL")
      expect(company.get_ticker).to eq("AAPL")
    end
  end

  describe "#get_exchanges" do
    it "returns exchanges" do
      stub_tickers
      company = described_class.new(ticker: "AAPL")
      expect(company.get_exchanges).to eq(["Nasdaq"])
    end
  end

  describe "#get_financials" do
    it "returns Financials via latest_tenk" do
      stub_tickers
      company = described_class.new(ticker: "AAPL")
      filing = build_filing(form: "10-K")
      stub_filing(filing)
      allow(company).to receive(:latest_tenk).and_return(filing)
      stub_sec_json(Edgar::Config.company_facts_url(320_193),
                    { "facts" => { "us-gaap" => {} } })
      result = company.get_financials
      expect(result).to be_a(Edgar::Financials).or be_nil
    end
  end

  describe "#get_quarterly_financials" do
    it "returns Financials via latest_tenq" do
      stub_tickers
      company = described_class.new(ticker: "AAPL")
      filing = build_filing(form: "10-Q")
      stub_filing(filing)
      allow(company).to receive(:latest_tenq).and_return(filing)
      stub_sec_json(Edgar::Config.company_facts_url(320_193),
                    { "facts" => { "us-gaap" => {} } })
      result = company.get_quarterly_financials
      expect(result).to be_a(Edgar::Financials).or be_nil
    end
  end

  describe "#business_category" do
    it "returns Operating Company for operating entity" do
      stub_submissions
      company = described_class.new(cik: 320_193)
      expect(company.business_category).to eq("Operating Company")
    end
  end

  describe "#is_fund" do
    it "returns false for operating company" do
      stub_submissions
      company = described_class.new(cik: 320_193)
      expect(company.is_fund).to be false
    end
  end

  describe "#is_operating_company" do
    it "returns true for operating company" do
      stub_submissions
      company = described_class.new(cik: 320_193)
      expect(company.is_operating_company).to be true
    end
  end

  describe "#is_financial_institution" do
    it "returns false for Apple" do
      stub_submissions
      company = described_class.new(cik: 320_193)
      expect(company.is_financial_institution).to be false
    end
  end

  describe "#is_foreign" do
    it "returns false for US company" do
      stub_submissions
      company = described_class.new(cik: 320_193)
      expect(company.is_foreign).to be false
    end
  end

  describe "#filer_type" do
    it "returns Domestic for US company" do
      stub_submissions
      company = described_class.new(cik: 320_193)
      expect(company.filer_type).to eq("Domestic")
    end
  end

  describe "#business_category edge cases" do
    it "returns Investment Manager for entity type including investment" do
      stub_sec_json(Edgar::Config.submissions_url(123_456), {
                      "entityType" => "investment manager",
                      "filings" => { "recent" => { "form" => [], "filingDate" => [], "accessionNumber" => [] } }
                    })
      company = described_class.new(cik: 123_456)
      expect(company.business_category).to eq("Investment Manager")
    end

    it "returns Bank for SIC 6021" do
      stub_sec_json(Edgar::Config.submissions_url(123_456), {
                      "entityType" => "operating",
                      "sic" => "6021",
                      "filings" => { "recent" => { "form" => [], "filingDate" => [], "accessionNumber" => [] } }
                    })
      company = described_class.new(cik: 123_456)
      expect(company.business_category).to eq("Bank")
    end

    it "returns Insurance Company for SIC 6311" do
      stub_sec_json(Edgar::Config.submissions_url(123_456), {
                      "entityType" => "operating",
                      "sic" => "6311",
                      "filings" => { "recent" => { "form" => [], "filingDate" => [], "accessionNumber" => [] } }
                    })
      company = described_class.new(cik: 123_456)
      expect(company.business_category).to eq("Insurance Company")
    end

    it "returns REIT for SIC 6798" do
      stub_sec_json(Edgar::Config.submissions_url(123_456), {
                      "entityType" => "operating",
                      "sic" => "6798",
                      "filings" => { "recent" => { "form" => [], "filingDate" => [], "accessionNumber" => [] } }
                    })
      company = described_class.new(cik: 123_456)
      expect(company.business_category).to eq("REIT")
    end

    it "returns Foreign filer_type for non-US state" do
      stub_sec_json(Edgar::Config.submissions_url(999_999), {
                      "name" => "Foreign Co",
                      "tickers" => [],
                      "exchanges" => [],
                      "entityType" => "operating",
                      "stateOfIncorporation" => "D8",
                      "filings" => { "recent" => { "form" => [], "filingDate" => [], "accessionNumber" => [] } }
                    })
      company = described_class.new(cik: 999_999)
      expect(company.filer_type).to eq("Foreign")
    end

    it "returns Domestic for DE incorporated company" do
      stub_sec_json(Edgar::Config.submissions_url(888_888), {
                      "name" => "DE Corp",
                      "tickers" => [],
                      "exchanges" => [],
                      "entityType" => "operating",
                      "stateOfIncorporation" => "DE",
                      "filings" => { "recent" => { "form" => [], "filingDate" => [], "accessionNumber" => [] } }
                    })
      company = described_class.new(cik: 888_888)
      expect(company.filer_type).to eq("Domestic")
    end
  end

  describe "#business_category fallback" do
    it "returns Operating Company for empty entity_type" do
      stub_sec_json(Edgar::Config.submissions_url(123_456), {
                      "entityType" => "",
                      "sic" => "9999",
                      "filings" => { "recent" => { "form" => [], "filingDate" => [], "accessionNumber" => [] } }
                    })
      company = described_class.new(cik: 123_456)
      expect(company.business_category).to eq("Operating Company")
    end
  end

  describe "#get_financials with fallbacks" do
    it "falls back to 20-F when no 10-K" do
      stub_submissions
      company = described_class.new(cik: 320_193)
      filing = build_filing(form: "20-F")
      stub_filing(filing)
      allow(company).to receive(:latest_tenk).and_return(nil)
      allow(company).to receive(:find_latest_filing_by_form).with("20-F").and_return(filing)
      stub_sec_json(Edgar::Config.company_facts_url(320_193), { "facts" => { "us-gaap" => {} } })
      result = company.get_financials
      expect(result).to be_a(Edgar::Financials)
    end

    it "returns nil when no annual filing found" do
      stub_submissions
      company = described_class.new(cik: 320_193)
      allow(company).to receive(:latest_tenk).and_return(nil)
      allow(company).to receive(:find_latest_filing_by_form).and_return(nil)
      expect(company.get_financials).to be_nil
    end
  end

  describe "#get_quarterly_financials with fallbacks" do
    it "falls back to 6-K when no 10-Q" do
      stub_submissions
      company = described_class.new(cik: 320_193)
      filing = build_filing(form: "6-K")
      stub_filing(filing)
      allow(company).to receive(:latest_tenq).and_return(nil)
      allow(company).to receive(:find_latest_filing_by_form).with("6-K").and_return(filing)
      stub_sec_json(Edgar::Config.company_facts_url(320_193), { "facts" => { "us-gaap" => {} } })
      result = company.get_quarterly_financials
      expect(result).to be_a(Edgar::Financials)
    end

    it "returns nil when no quarterly filing found" do
      stub_submissions
      company = described_class.new(cik: 320_193)
      allow(company).to receive(:latest_tenq).and_return(nil)
      allow(company).to receive(:find_latest_filing_by_form).and_return(nil)
      expect(company.get_quarterly_financials).to be_nil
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

  describe ".search" do
    before do
      described_class.clear_search_cache!
      stub_sec_json(Edgar::Config.tickers_url, {
                      "0" => { "cik_str" => 320_193, "ticker" => "AAPL", "title" => "Apple Inc." },
                      "1" => { "cik_str" => 1_806_199, "ticker" => "GOOGL", "title" => "Alphabet Inc." },
                      "2" => { "cik_str" => 1_087_864, "ticker" => "AAP", "title" => "Advance Auto Parts Inc." }
                    })
    end

    it "finds companies by ticker" do
      results = described_class.search("AAPL")
      expect(results.length).to be >= 1
      expect(results.first[:ticker]).to eq("AAPL")
    end

    it "finds companies by name" do
      results = described_class.search("Apple")
      expect(results.length).to be >= 1
      expect(results.first[:ticker]).to eq("AAPL")
    end

    it "is case insensitive" do
      results = described_class.search("aapl")
      expect(results).not_to be_empty
    end

    it "respects limit" do
      results = described_class.search("a", limit: 2)
      expect(results.length).to be <= 2
    end

    it "returns empty for no matches" do
      results = described_class.search("NoSuchCompanyXYZ123")
      expect(results).to be_empty
    end

    it "returns empty for empty query" do
      results = described_class.search("")
      expect(results).to be_empty
    end
  end
end
