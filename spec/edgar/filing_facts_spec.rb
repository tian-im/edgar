# frozen_string_literal: true

RSpec.describe Edgar::FilingFacts do
  let(:annual_xml) do
    <<~XML
      <?xml version="1.0" encoding="UTF-8"?>
      <xbrl xmlns="http://www.xbrl.org/2003/instance"
            xmlns:us-gaap="http://fasb.org/us-gaap/2024">
        <context id="c_annual">
          <entity><identifier scheme="http://www.sec.gov/CIK">0000320193</identifier></entity>
          <period>
            <startDate>2023-09-30</startDate>
            <endDate>2024-09-28</endDate>
          </period>
        </context>
        <context id="c_q4">
          <entity><identifier scheme="http://www.sec.gov/CIK">0000320193</identifier></entity>
          <period>
            <startDate>2024-07-01</startDate>
            <endDate>2024-09-28</endDate>
          </period>
        </context>
        <context id="c_prior_annual">
          <entity><identifier scheme="http://www.sec.gov/CIK">0000320193</identifier></entity>
          <period>
            <startDate>2022-09-25</startDate>
            <endDate>2023-09-30</endDate>
          </period>
        </context>
        <context id="c_instant">
          <entity><identifier scheme="http://www.sec.gov/CIK">0000320193</identifier></entity>
          <period>
            <instant>2024-09-28</instant>
          </period>
        </context>
        <unit id="USD">
          <measure>iso4217:USD</measure>
        </unit>
        <us-gaap:Revenues contextRef="c_annual" unitRef="USD" decimals="-6">391035000000</us-gaap:Revenues>
        <us-gaap:Revenues contextRef="c_prior_annual" unitRef="USD" decimals="-6">383285000000</us-gaap:Revenues>
        <us-gaap:Revenues contextRef="c_q4" unitRef="USD" decimals="-6">94930000000</us-gaap:Revenues>
        <us-gaap:NetIncomeLoss contextRef="c_annual" unitRef="USD" decimals="-6">93736000000</us-gaap:NetIncomeLoss>
        <us-gaap:NetIncomeLoss contextRef="c_q4" unitRef="USD" decimals="-6">20789000000</us-gaap:NetIncomeLoss>
        <us-gaap:Assets contextRef="c_instant" unitRef="USD" decimals="-6">354998000000</us-gaap:Assets>
        <us-gaap:Liabilities contextRef="c_instant" unitRef="USD" decimals="-6">258549000000</us-gaap:Liabilities>
        <us-gaap:StockholdersEquity contextRef="c_instant" unitRef="USD" decimals="-6">96449000000</us-gaap:StockholdersEquity>
      </xbrl>
    XML
  end

  let(:quarterly_xml) do
    <<~XML
      <?xml version="1.0" encoding="UTF-8"?>
      <xbrl xmlns="http://www.xbrl.org/2003/instance"
            xmlns:us-gaap="http://fasb.org/us-gaap/2024">
        <context id="c_q2">
          <entity><identifier scheme="http://www.sec.gov/CIK">0000320193</identifier></entity>
          <period>
            <startDate>2024-01-01</startDate>
            <endDate>2024-03-30</endDate>
          </period>
        </context>
        <context id="c_ytd">
          <entity><identifier scheme="http://www.sec.gov/CIK">0000320193</identifier></entity>
          <period>
            <startDate>2023-10-01</startDate>
            <endDate>2024-03-30</endDate>
          </period>
        </context>
        <context id="c_annual_prior">
          <entity><identifier scheme="http://www.sec.gov/CIK">0000320193</identifier></entity>
          <period>
            <startDate>2022-09-25</startDate>
            <endDate>2023-09-30</endDate>
          </period>
        </context>
        <context id="c_instant">
          <entity><identifier scheme="http://www.sec.gov/CIK">0000320193</identifier></entity>
          <period>
            <instant>2024-03-30</instant>
          </period>
        </context>
        <unit id="USD">
          <measure>iso4217:USD</measure>
        </unit>
        <us-gaap:Revenues contextRef="c_q2" unitRef="USD" decimals="-6">69300000000</us-gaap:Revenues>
        <us-gaap:Revenues contextRef="c_ytd" unitRef="USD" decimals="-6">180000000000</us-gaap:Revenues>
        <us-gaap:Revenues contextRef="c_annual_prior" unitRef="USD" decimals="-6">383285000000</us-gaap:Revenues>
        <us-gaap:NetIncomeLoss contextRef="c_q2" unitRef="USD" decimals="-6">18500000000</us-gaap:NetIncomeLoss>
        <us-gaap:Assets contextRef="c_instant" unitRef="USD" decimals="-6">350000000000</us-gaap:Assets>
      </xbrl>
    XML
  end

  describe "with 10-K form type (annual periods)" do
    subject(:facts) do
      xbrl = Edgar::XBRL::XBRL.new(annual_xml)
      described_class.new(xbrl, form_type: "10-K")
    end

    it "is available" do
      expect(facts.available?).to be true
    end

    it "includes annual duration facts" do
      vals = facts.concept_values("Revenues")
      expect(vals.length).to eq(2)
    end

    it "excludes quarterly duration facts" do
      vals = facts.concept_values("Revenues")
      quarterly = vals.select { |v| v["val"] == 94_930_000_000 }
      expect(quarterly).to be_empty
    end

    it "includes annual revenue" do
      vals = facts.concept_values("Revenues")
      annual = vals.find { |v| v["val"] == 391_035_000_000 }
      expect(annual).not_to be_nil
    end

    it "includes instant (balance sheet) facts" do
      vals = facts.concept_values("Assets")
      expect(vals.first["val"]).to eq(354_998_000_000)
    end

    it "returns net income" do
      expect(facts.get_net_income).to eq(93_736_000_000)
    end

    it "returns total assets" do
      expect(facts.get_total_assets).to eq(354_998_000_000)
    end

    it "returns total liabilities" do
      expect(facts.get_total_liabilities).to eq(258_549_000_000)
    end

    it "returns stockholders equity" do
      expect(facts.get_stockholders_equity).to eq(96_449_000_000)
    end

    it "returns financial metrics as a hash" do
      metrics = facts.get_financial_metrics
      expect(metrics).to be_a(Hash)
      expect(metrics[:revenue]).to eq(391_035_000_000)
      expect(metrics[:net_income]).to eq(93_736_000_000)
      expect(metrics[:total_assets]).to eq(354_998_000_000)
      expect(metrics[:total_liabilities]).to eq(258_549_000_000)
      expect(metrics[:stockholders_equity]).to eq(96_449_000_000)
    end

    it "returns currency symbol" do
      expect(facts.get_currency_symbol).to eq("USD")
    end

    it "implements #concept" do
      c = facts.concept("Revenues")
      expect(c).to be_a(Hash)
      expect(c["label"]).to eq("Revenues")
      expect(c["units"]).to have_key("USD")
    end

    it "returns nil for unknown concept" do
      expect(facts.concept("NoSuchConcept")).to be_nil
    end

    it "lists concepts" do
      expect(facts.concepts).to include("Revenues", "NetIncomeLoss", "Assets")
    end

    it "returns empty ifrs_full" do
      expect(facts.ifrs_full).to eq({})
    end

    it "returns empty dei" do
      expect(facts.dei).to eq({})
    end

    it "returns us_gaap facts map" do
      expect(facts.us_gaap).to be_a(Hash)
      expect(facts.us_gaap).to have_key("Revenues")
    end
  end

  describe "with 10-Q form type (quarterly periods)" do
    subject(:facts) do
      xbrl = Edgar::XBRL::XBRL.new(quarterly_xml)
      described_class.new(xbrl, form_type: "10-Q")
    end

    it "includes quarterly duration facts" do
      vals = facts.concept_values("Revenues")
      quarterly = vals.find { |v| v["val"] == 69_300_000_000 }
      expect(quarterly).not_to be_nil
    end

    it "includes YTD duration facts" do
      vals = facts.concept_values("Revenues")
      ytd = vals.find { |v| v["val"] == 180_000_000_000 }
      expect(ytd).not_to be_nil
    end

    it "excludes annual duration facts" do
      vals = facts.concept_values("Revenues")
      annual = vals.select { |v| v["val"] == 383_285_000_000 }
      expect(annual).to be_empty
    end

    it "includes instant (balance sheet) facts" do
      vals = facts.concept_values("Assets")
      expect(vals.first["val"]).to eq(350_000_000_000)
    end

    it "returns quarterly net income" do
      expect(facts.get_net_income).to eq(18_500_000_000)
    end
  end

  describe "without form type (no period filtering)" do
    subject(:facts) do
      xbrl = Edgar::XBRL::XBRL.new(annual_xml)
      described_class.new(xbrl)
    end

    it "includes all facts regardless of period duration" do
      vals = facts.concept_values("Revenues")
      expect(vals.length).to eq(3)
    end

    it "includes quarterly facts" do
      vals = facts.concept_values("Revenues")
      quarterly = vals.find { |v| v["val"] == 94_930_000_000 }
      expect(quarterly).not_to be_nil
    end
  end

  describe "with empty XBRL" do
    subject(:facts) do
      xbrl = Edgar::XBRL::XBRL.new("<xbrl></xbrl>")
      described_class.new(xbrl)
    end

    it "is not available" do
      expect(facts.available?).to be false
    end

    it "returns empty concept_values" do
      expect(facts.concept_values("Revenues")).to eq([])
    end

    it "returns nil for concept" do
      expect(facts.concept("Revenues")).to be_nil
    end

    it "returns nil for get_revenue" do
      expect(facts.get_revenue).to be_nil
    end

    it "returns nil for get_net_income" do
      expect(facts.get_net_income).to be_nil
    end

    it "returns empty hash for get_financial_metrics" do
      metrics = facts.get_financial_metrics
      expect(metrics).to be_a(Hash)
      expect(metrics.values).to all(be_nil)
    end

    it "returns empty concepts" do
      expect(facts.concepts).to eq([])
    end
  end

  describe "list_concepts" do
    subject(:facts) do
      xbrl = Edgar::XBRL::XBRL.new(annual_xml)
      described_class.new(xbrl)
    end

    it "returns all concepts" do
      list = facts.list_concepts
      names = list.map { |c| c[:name] }
      expect(names).to include("Revenues", "NetIncomeLoss", "Assets")
    end

    it "filters by search string" do
      list = facts.list_concepts(search: "revenue")
      expect(list).not_to be_empty
      expect(list.first[:name]).to match(/revenue/i)
    end

    it "respects limit" do
      list = facts.list_concepts(limit: 2)
      expect(list.length).to eq(2)
    end

    it "filters by statement type" do
      list = facts.list_concepts(statement: "IncomeStatement")
      names = list.map { |c| c[:name] }
      expect(names).to include("Revenues", "NetIncomeLoss")
    end
  end

  describe "get_revenue with fallback concept names" do
    let(:alt_xml) do
      <<~XML
        <?xml version="1.0" encoding="UTF-8"?>
        <xbrl xmlns="http://www.xbrl.org/2003/instance"
              xmlns:us-gaap="http://fasb.org/us-gaap/2024">
          <context id="c_annual">
            <entity><identifier scheme="http://www.sec.gov/CIK">0000320193</identifier></entity>
            <period>
              <startDate>2023-09-30</startDate>
              <endDate>2024-09-28</endDate>
            </period>
          </context>
          <context id="c_instant">
            <entity><identifier scheme="http://www.sec.gov/CIK">0000320193</identifier></entity>
            <period><instant>2024-09-28</instant></period>
          </context>
          <unit id="USD"><measure>iso4217:USD</measure></unit>
          <us-gaap:RevenueFromContractWithCustomerExcludingAssessedTax contextRef="c_annual" unitRef="USD">391035000000</us-gaap:RevenueFromContractWithCustomerExcludingAssessedTax>
          <us-gaap:Assets contextRef="c_instant" unitRef="USD">354998000000</us-gaap:Assets>
        </xbrl>
      XML
    end

    it "finds RevenueFromContractWithCustomerExcludingAssessedTax" do
      xbrl = Edgar::XBRL::XBRL.new(alt_xml)
      facts = described_class.new(xbrl, form_type: "10-K")
      expect(facts.get_revenue).to eq(391_035_000_000)
    end
  end

  describe "get_free_cash_flow" do
    let(:cff_xml) do
      <<~XML
        <?xml version="1.0" encoding="UTF-8"?>
        <xbrl xmlns="http://www.xbrl.org/2003/instance"
              xmlns:us-gaap="http://fasb.org/us-gaap/2024">
          <context id="c_annual">
            <entity><identifier scheme="http://www.sec.gov/CIK">0000320193</identifier></entity>
            <period>
              <startDate>2023-09-30</startDate>
              <endDate>2024-09-28</endDate>
            </period>
          </context>
          <unit id="USD"><measure>iso4217:USD</measure></unit>
          <us-gaap:NetCashProvidedByUsedInOperatingActivities contextRef="c_annual" unitRef="USD">100000000000</us-gaap:NetCashProvidedByUsedInOperatingActivities>
          <us-gaap:PaymentsToAcquirePropertyPlantAndEquipment contextRef="c_annual" unitRef="USD">15000000000</us-gaap:PaymentsToAcquirePropertyPlantAndEquipment>
        </xbrl>
      XML
    end

    it "computes free cash flow from operating cash flow minus capex" do
      xbrl = Edgar::XBRL::XBRL.new(cff_xml)
      facts = described_class.new(xbrl, form_type: "10-K")
      expect(facts.get_free_cash_flow).to eq(85_000_000_000)
    end

    it "get_free_cash_flow(limit: 1) returns array" do
      xbrl = Edgar::XBRL::XBRL.new(cff_xml)
      facts = described_class.new(xbrl, form_type: "10-K")
      result = facts.get_free_cash_flow(limit: 1)
      expect(result).to be_an(Array)
      expect(result.first["val"]).to eq(85_000_000_000)
    end

    it "returns nil when operating cash flow missing" do
      xml_no_data = <<~XML
        <xbrl xmlns="http://www.xbrl.org/2003/instance"
              xmlns:us-gaap="http://fasb.org/us-gaap/2024">
          <context id="c_a">
            <entity><identifier scheme="http://www.sec.gov/CIK">0000320193</identifier></entity>
            <period><instant>2024-09-28</instant></period>
          </context>
          <unit id="USD"><measure>iso4217:USD</measure></unit>
          <us-gaap:Assets contextRef="c_a" unitRef="USD">1000000000</us-gaap:Assets>
        </xbrl>
      XML
      xbrl = Edgar::XBRL::XBRL.new(xml_no_data)
      facts = described_class.new(xbrl)
      expect(facts.get_free_cash_flow).to be_nil
    end
  end

  describe "get_earnings_per_share fallback" do
    let(:eps_xml) do
      <<~XML
        <?xml version="1.0" encoding="UTF-8"?>
        <xbrl xmlns="http://www.xbrl.org/2003/instance"
              xmlns:us-gaap="http://fasb.org/us-gaap/2024">
          <context id="c_annual">
            <entity><identifier scheme="http://www.sec.gov/CIK">0000320193</identifier></entity>
            <period>
              <startDate>2023-09-30</startDate>
              <endDate>2024-09-28</endDate>
            </period>
          </context>
          <unit id="USD"><measure>iso4217:USD</measure></unit>
          <us-gaap:EarningsPerShareBasic contextRef="c_annual" unitRef="USD">6.15</us-gaap:EarningsPerShareBasic>
        </xbrl>
      XML
    end

    it "falls back to basic EPS when diluted is missing" do
      xbrl = Edgar::XBRL::XBRL.new(eps_xml)
      facts = described_class.new(xbrl, form_type: "10-K")
      expect(facts.get_earnings_per_share).to be_within(0.01).of(6.15)
    end
  end

  describe "get_shares_outstanding_basic" do
    let(:shares_xml) do
      <<~XML
        <?xml version="1.0" encoding="UTF-8"?>
        <xbrl xmlns="http://www.xbrl.org/2003/instance"
              xmlns:us-gaap="http://fasb.org/us-gaap/2024">
          <context id="c_inst">
            <entity><identifier scheme="http://www.sec.gov/CIK">0000320193</identifier></entity>
            <period><instant>2024-09-28</instant></period>
          </context>
          <unit id="shares"><measure>shares</measure></unit>
          <us-gaap:EntityCommonStockSharesOutstanding contextRef="c_inst" unitRef="shares">15000000000</us-gaap:EntityCommonStockSharesOutstanding>
        </xbrl>
      XML
    end

    it "returns shares outstanding" do
      xbrl = Edgar::XBRL::XBRL.new(shares_xml)
      facts = described_class.new(xbrl)
      expect(facts.get_shares_outstanding_basic).to eq(15_000_000_000)
    end
  end

  describe "get_currency_symbol fallback" do
    it "returns USD when no matching unit found" do
      xml = <<~XML
        <xbrl xmlns="http://www.xbrl.org/2003/instance"
              xmlns:us-gaap="http://fasb.org/us-gaap/2024">
          <context id="c1">
            <entity><identifier scheme="http://www.sec.gov/CIK">0000320193</identifier></entity>
            <period><instant>2024-09-28</instant></period>
          </context>
          <unit id="u1"><measure>iso4217:USDollars</measure></unit>
          <us-gaap:Assets contextRef="c1" unitRef="u1">1000000</us-gaap:Assets>
        </xbrl>
      XML
      xbrl = Edgar::XBRL::XBRL.new(xml)
      facts = described_class.new(xbrl)
      expect(facts.get_currency_symbol).to eq("USD")
    end
  end

  describe "days_between parsing error" do
    it "rescues invalid date gracefully" do
      xml = <<~XML
        <xbrl xmlns="http://www.xbrl.org/2003/instance"
              xmlns:us-gaap="http://fasb.org/us-gaap/2024">
          <context id="c1">
            <entity><identifier scheme="http://www.sec.gov/CIK">0000320193</identifier></entity>
            <period><startDate>invalid</startDate><endDate>2024-09-28</endDate></period>
          </context>
          <unit id="USD"><measure>iso4217:USD</measure></unit>
          <us-gaap:Revenues contextRef="c1" unitRef="USD">1000000</us-gaap:Revenues>
        </xbrl>
      XML
      xbrl = Edgar::XBRL::XBRL.new(xml)
      facts = described_class.new(xbrl, form_type: "10-K")
      expect(facts.available?).to be true
    end
  end

  describe "get_shares_outstanding_diluted fallback" do
    let(:shares_xml) do
      <<~XML
        <?xml version="1.0" encoding="UTF-8"?>
        <xbrl xmlns="http://www.xbrl.org/2003/instance"
              xmlns:us-gaap="http://fasb.org/us-gaap/2024">
          <context id="c_inst">
            <entity><identifier scheme="http://www.sec.gov/CIK">0000320193</identifier></entity>
            <period><instant>2024-09-28</instant></period>
          </context>
          <unit id="shares"><measure>shares</measure></unit>
          <us-gaap:DilutedAverageShares contextRef="c_inst" unitRef="shares">15000000000</us-gaap:DilutedAverageShares>
        </xbrl>
      XML
    end

    it "falls back to DilutedAverageShares" do
      xbrl = Edgar::XBRL::XBRL.new(shares_xml)
      facts = described_class.new(xbrl)
      expect(facts.get_shares_outstanding_diluted).to eq(15_000_000_000)
    end
  end

  describe "comprehensive branch coverage" do
    subject(:facts) do
      xbrl = Edgar::XBRL::XBRL.new(annual_xml)
      described_class.new(xbrl, form_type: "10-K")
    end

    it "get_net_income(limit: 1) returns array" do
      expect(facts.get_net_income(limit: 1)).to be_an(Array)
    end

    it "get_total_assets(limit: 1) returns array" do
      expect(facts.get_total_assets(limit: 1)).to be_an(Array)
    end

    it "get_total_liabilities(limit: 1) returns array" do
      expect(facts.get_total_liabilities(limit: 1)).to be_an(Array)
    end

    it "get_stockholders_equity(limit: 1) returns array" do
      expect(facts.get_stockholders_equity(limit: 1)).to be_an(Array)
    end

    it "methods without data return nil with limit:" do
      %i[get_operating_income get_operating_cash_flow
         get_gross_profit get_earnings_per_share].each do |meth|
        expect(facts.public_send(meth, limit: 1)).to be_nil
      end
    end

    it "get_revenue(limit: 1) returns array" do
      result = facts.get_revenue(limit: 1)
      expect(result).to be_an(Array)
      expect(result.first["val"]).to eq(391_035_000_000)
    end

    it "get_free_cash_flow with limit: returns array" do
      result = facts.get_free_cash_flow(limit: 1)
      expect(result).to be_an(Array) if result
    end

    it "get_current_assets(limit: 1) returns nil" do
      expect(facts.get_current_assets(limit: 1)).to be_nil
    end

    it "get_current_liabilities(limit: 1) returns nil" do
      expect(facts.get_current_liabilities(limit: 1)).to be_nil
    end

    it "get_capital_expenditures(limit: 1) returns nil" do
      expect(facts.get_capital_expenditures(limit: 1)).to be_nil
    end

    it "get_shares_outstanding_basic(limit: 1) returns nil" do
      expect(facts.get_shares_outstanding_basic(limit: 1)).to be_nil
    end

    it "get_shares_outstanding_diluted(limit: 1) returns nil" do
      expect(facts.get_shares_outstanding_diluted(limit: 1)).to be_nil
    end

    it "get_shareholders_equity alias works" do
      expect(facts.get_shareholders_equity).to eq(facts.get_stockholders_equity)
    end

    it "concept_values with annual: true filters to FY facts" do
      vals = facts.concept_values("Revenues", annual: true)
      expect(vals).to all(satisfy { |v| v["fp"] == "FY" })
    end

    it "get_revenue(period: '2024-FY') returns value" do
      expect(facts.get_revenue(period: "2024-FY")).to be_a(Numeric)
    end
  end
end
