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

    it "returns empty concepts" do
      expect(facts.concepts).to eq([])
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

  describe "days_between parsing error" do
    it "rescues invalid date gracefully" do
      xml = <<~XML
        <?xml version="1.0" encoding="UTF-8"?>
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

    it "get_shareholders_equity(limit: 1) returns array" do
      expect(facts.get_shareholders_equity(limit: 1)).to be_an(Array)
    end

    it "methods without data return nil with limit:" do
      %i[get_operating_income get_gross_profit].each do |meth|
        expect(facts.public_send(meth, limit: 1)).to be_nil
      end
    end

    it "methods without data return nil without limit:" do
      %i[get_operating_income get_gross_profit].each do |meth|
        expect(facts.public_send(meth)).to be_nil
      end
    end

    it "get_revenue(limit: 1) returns array" do
      result = facts.get_revenue(limit: 1)
      expect(result).to be_an(Array)
      expect(result.first["val"]).to eq(391_035_000_000)
    end

    it "get_stockholders_equity alias works" do
      expect(facts.get_stockholders_equity).to eq(facts.get_shareholders_equity)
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
