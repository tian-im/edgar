RSpec.describe Edgar::Config do
  describe "constants" do
    it "has SEC_BASE_URL" do
      expect(Edgar::Config::SEC_BASE_URL).to eq("https://www.sec.gov")
    end

    it "has SEC_DATA_URL" do
      expect(Edgar::Config::SEC_DATA_URL).to eq("https://data.sec.gov")
    end

    it "has EDGAR_RATE_LIMIT_PER_SEC" do
      expect(Edgar::Config::EDGAR_RATE_LIMIT_PER_SEC).to eq(9)
    end

    it "reads EDGAR_IDENTITY from env" do
      expect(Edgar::Config::EDGAR_IDENTITY).to be_a(String)
    end
  end

  describe ".user_agent" do
    it "includes the identity and version" do
      ua = Edgar::Config.user_agent
      expect(ua).to include(Edgar::Config::EDGAR_IDENTITY)
      expect(ua).to include(Edgar::VERSION)
    end
  end

  describe ".submissions_url" do
    it "pads CIK to 10 digits" do
      url = Edgar::Config.submissions_url(320_193)
      expect(url).to eq("https://data.sec.gov/submissions/CIK0000320193.json")
    end
  end

  describe ".company_facts_url" do
    it "pads CIK to 10 digits" do
      url = Edgar::Config.company_facts_url(320_193)
      expect(url).to eq("https://data.sec.gov/api/xbrl/companyfacts/CIK0000320193.json")
    end
  end

  describe ".full_index_url" do
    it "builds the quarterly index URL" do
      url = Edgar::Config.full_index_url(2024, 1)
      expect(url).to eq("https://www.sec.gov/Archives/edgar/full-index/2024/QTR1/company.gz")
    end

    it "accepts a custom type" do
      url = Edgar::Config.full_index_url(2024, 2, "master")
      expect(url).to eq("https://www.sec.gov/Archives/edgar/full-index/2024/QTR2/master.gz")
    end
  end

  describe ".daily_index_url" do
    it "builds the daily index URL" do
      url = Edgar::Config.daily_index_url(2024, 1, "20240101")
      expect(url).to eq("https://www.sec.gov/Archives/edgar/daily-index/2024/QTR1/20240101.idx")
    end
  end

  describe ".filing_homepage_url" do
    it "builds the filing homepage URL" do
      url = Edgar::Config.filing_homepage_url(320_193, "0000320193-24-000123")
      expect(url).to eq("https://www.sec.gov/Archives/edgar/data/320193/0000320193-24-000123-index.html")
    end
  end

  describe ".filing_text_url" do
    it "builds the filing text URL with dashes removed from dir" do
      url = Edgar::Config.filing_text_url(320_193, "0000320193-24-000123")
      expect(url).to eq("https://www.sec.gov/Archives/edgar/data/320193/000032019324000123/0000320193-24-000123.txt")
    end
  end

  describe ".filing_dir_url" do
    it "builds the filing directory URL" do
      url = Edgar::Config.filing_dir_url(320_193, "0000320193-24-000123")
      expect(url).to eq("https://www.sec.gov/Archives/edgar/data/320193/000032019324000123")
    end
  end

  describe ".tickers_url" do
    it "returns the company tickers URL" do
      url = Edgar::Config.tickers_url
      expect(url).to eq("https://www.sec.gov/files/company_tickers.json")
    end
  end
end
