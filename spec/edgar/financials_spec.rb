# frozen_string_literal: true

RSpec.describe Edgar::Financials do
  let(:facts_data) do
    {
      "facts" => {
        "us-gaap" => {
          "Revenues" => {
            "label" => "Revenues",
            "units" => {
              "USD" => [
                { "end" => "2024-09-28", "val" => 391_035_000_000 },
                { "end" => "2023-09-30", "val" => 383_285_000_000 }
              ]
            }
          },
          "NetIncomeLoss" => {
            "label" => "Net Income (Loss)",
            "units" => {
              "USD" => [
                { "end" => "2024-09-28", "val" => 93_736_000_000 }
              ]
            }
          }
        }
      }
    }
  end

  subject(:financials) { described_class.new(cik: 320_193) }

  before do
    stub_sec_json(Edgar::Config.company_facts_url(320_193), facts_data)
  end

  describe "#available?" do
    it "returns true when facts are present" do
      expect(financials.available?).to be true
    end
  end

  describe "#income_statement" do
    it "returns structured income statement data" do
      result = financials.income_statement(periods: 1)
      expect(result).to have_key("Revenues")
      expect(result["Revenues"][:label]).to eq("Revenues")
      expect(result["Revenues"][:values].first["val"]).to eq(391_035_000_000)
    end
  end

  describe "#balance_sheet" do
    it "returns structured balance sheet" do
      result = financials.balance_sheet(periods: 1)
      expect(result).to be_a(Hash)
    end
  end

  describe "#cashflow_statement" do
    it "returns structured cash flow" do
      result = financials.cashflow_statement(periods: 1)
      expect(result).to be_a(Hash)
    end
  end

  describe "#statement_of_equity" do
    it "returns structured equity statement" do
      result = financials.statement_of_equity(periods: 1)
      expect(result).to be_a(Hash)
    end
  end

  describe "#comprehensive_income" do
    it "returns structured comprehensive income" do
      result = financials.comprehensive_income(periods: 1)
      expect(result).to be_a(Hash)
    end
  end

  describe "delegated financial accessors" do
    it "delegates get_revenue" do
      expect(financials.get_revenue).to eq(391_035_000_000)
    end

    it "delegates get_net_income" do
      expect(financials.get_net_income).to eq(93_736_000_000)
    end

    it "delegates get_currency_symbol" do
      expect(financials.get_currency_symbol).to eq("$")
    end

    it "delegates get_financial_metrics" do
      metrics = financials.get_financial_metrics
      expect(metrics[:revenue]).to eq(391_035_000_000)
      # New keys added to match Python edgartools get_financial_metrics
      expect(metrics).to have_key(:shares_outstanding_basic)
      expect(metrics).to have_key(:shares_outstanding_diluted)
    end

    it "get_revenue with limit: returns array" do
      expect(financials.get_revenue(limit: 1)).to be_an(Array)
    end
  end

  describe "delegated accessors returning nil" do
    %i[get_operating_income get_total_liabilities get_shareholders_equity
       get_operating_cash_flow get_gross_profit get_earnings_per_share
       get_current_assets get_current_liabilities get_capital_expenditures
       get_shares_outstanding_basic get_shares_outstanding_diluted
       get_total_assets get_free_cash_flow].each do |method|
      it "##{method}" do
        expect(financials.public_send(method)).to be_nil
      end
    end

    it "get_stockholders_equity alias returns nil" do
      expect(financials.get_stockholders_equity).to be_nil
    end
  end

  describe "Financials-specific accessors" do
    it "get_operating_cash_flow(limit: 1) returns nil" do
      expect(financials.get_operating_cash_flow(limit: 1)).to be_nil
    end

    it "get_free_cash_flow returns nil when components missing" do
      expect(financials.get_free_cash_flow).to be_nil
    end

    it "get_earnings_per_share(limit: 1) returns nil" do
      expect(financials.get_earnings_per_share(limit: 1)).to be_nil
    end

    it "get_current_assets(limit: 1) returns nil" do
      expect(financials.get_current_assets(limit: 1)).to be_nil
    end

    it "get_current_liabilities(limit: 1) returns nil" do
      expect(financials.get_current_liabilities(limit: 1)).to be_nil
    end

    it "get_capital_expenditures(limit: 1) returns nil" do
      expect(financials.get_capital_expenditures(limit: 1)).to be_nil
    end

    it "get_shares_outstanding_basic(limit: 1) returns nil" do
      expect(financials.get_shares_outstanding_basic(limit: 1)).to be_nil
    end

    it "get_shares_outstanding_diluted(limit: 1) returns nil" do
      expect(financials.get_shares_outstanding_diluted(limit: 1)).to be_nil
    end

    it "get_shareholders_equity(limit: 1) returns nil" do
      expect(financials.get_shareholders_equity(limit: 1)).to be_nil
    end
  end

  describe "get_financial_metrics with ratio data" do
    let(:ratio_data) do
      { "facts" => { "us-gaap" => {
        "AssetsCurrent" => {
          "label" => "Current Assets",
          "units" => { "USD" => [{ "end" => "2024-09-28", "val" => 150_000_000_000 }] }
        },
        "LiabilitiesCurrent" => {
          "label" => "Current Liabilities",
          "units" => { "USD" => [{ "end" => "2024-09-28", "val" => 100_000_000_000 }] }
        },
        "Assets" => {
          "label" => "Total Assets",
          "units" => { "USD" => [{ "end" => "2024-09-28", "val" => 350_000_000_000 }] }
        },
        "Liabilities" => {
          "label" => "Total Liabilities",
          "units" => { "USD" => [{ "end" => "2024-09-28", "val" => 200_000_000_000 }] }
        }
      } } }
    end

    before do
      stub_sec_json(Edgar::Config.company_facts_url(999_997), ratio_data)
    end

    it "calculates current_ratio and debt_to_assets" do
      fin = described_class.new(cik: 999_997)
      metrics = fin.get_financial_metrics
      expect(metrics[:current_ratio]).to eq(1.5)
      expect(metrics[:debt_to_assets]).to be_within(0.001).of(0.5714)
    end
  end

  describe "get_free_cash_flow with data" do
    let(:fcf_data) do
      { "facts" => { "us-gaap" => {
        "NetCashProvidedByUsedInOperatingActivities" => {
          "label" => "Op CF", "units" => { "USD" => [{ "end" => "2024-09-28", "val" => 110_000_000_000 }] }
        },
        "PaymentsToAcquirePropertyPlantAndEquipment" => {
          "label" => "Capex", "units" => { "USD" => [{ "end" => "2024-09-28", "val" => -10_000_000_000 }] }
        }
      } } }
    end

    before do
      stub_sec_json(Edgar::Config.company_facts_url(999_998), fcf_data)
    end

    it "get_free_cash_flow returns op_cf - capex" do
      fin = described_class.new(cik: 999_998)
      expect(fin.get_free_cash_flow).to eq(100_000_000_000)
    end

    it "get_free_cash_flow(limit: 1) returns array" do
      fin = described_class.new(cik: 999_998)
      result = fin.get_free_cash_flow(limit: 1)
      expect(result).to be_an(Array)
      expect(result.first["val"]).to eq(100_000_000_000)
    end
  end

  describe "get_currency_symbol with FilingFacts" do
    it "returns USD symbol via FilingFacts path" do
      xbrl = Edgar::XBRL::XBRL.new("<xbrl></xbrl>")
      ff = Edgar::FilingFacts.new(xbrl)
      fin = described_class.new(facts: ff)
      expect(fin.get_currency_symbol).to eq("$")
    end

    it "returns USD symbol from FilingFacts-formatted us_gaap (Array branch)" do
      # Simulate FilingFacts#us_gaap format: Hash<String, Array> with "unit" key
      fake = Struct.new(:us_gaap).new({ "Revenues" => [{ "unit" => "USD", "val" => 100 }] })
      def fake.respond_to?(method, *args)
        [:us_gaap].include?(method) || super
      end
      fin = described_class.new(facts: fake)
      expect(fin.get_currency_symbol).to eq("$")
    end

    it "returns raw unit for unknown currency code from FilingFacts-formatted us_gaap" do
      fake = Struct.new(:us_gaap).new({ "Revenues" => [{ "unit" => "XXX", "val" => 100 }] })
      def fake.respond_to?(method, *args)
        [:us_gaap].include?(method) || super
      end
      fin = described_class.new(facts: fake)
      expect(fin.get_currency_symbol).to eq("XXX")
    end

    it "follows facts_map fallback when us_gaap has no match" do
      # Use a Struct with both us_gaap and facts_map methods
      fake = Struct.new(:us_gaap, :facts_map).new({}, { "Revenues" => [{ "unit" => "USD", "val" => 100 }] })
      def fake.respond_to?(method, *args)
        %i[us_gaap facts_map].include?(method) || super
      end
      fin = described_class.new(facts: fake)
      expect(fin.get_currency_symbol).to eq("$")
    end

    it "returns raw unit for unknown currency code from us-gaap" do
      data_with_unknown = { "facts" => { "us-gaap" => {
        "Revenues" => { "label" => "Revenues", "units" => { "XXX" => [{ "val" => 100 }] } }
      } } }
      stub_sec_json(Edgar::Config.company_facts_url(999_996), data_with_unknown)
      fin = described_class.new(cik: 999_996)
      expect(fin.get_currency_symbol).to eq("XXX")
    end

    it "returns raw unit for unknown currency code from facts_map" do
      fake = Struct.new(:us_gaap, :facts_map).new({}, { "Revenues" => [{ "unit" => "XXX", "val" => 100 }] })
      def fake.respond_to?(method, *args)
        %i[us_gaap facts_map].include?(method) || super
      end
      fin = described_class.new(facts: fake)
      expect(fin.get_currency_symbol).to eq("XXX")
    end
  end

  describe "with facts object" do
    it "accepts pre-built EntityFacts" do
      ef = Edgar::EntityFacts.new(cik: 320_193)
      fin = described_class.new(facts: ef)
      expect(fin.available?).to be true
    end
  end

  describe ".extract" do
    let(:filing) { build_filing }

    before do
      stub_request(:get, filing.homepage_url)
        .to_return(status: 200, body: "<html></html>")
    end

    it "creates Financials from a filing, falling back to EntityFacts when no XBRL" do
      result = described_class.extract(filing)
      expect(result).to be_a(described_class)
      expect(result.available?).to be true
    end

    it "uses FilingFacts when XBRL is available from the filing" do
      doc_seq1 = Edgar::Attachment.new(
        sequence_number: 1,
        description: "XBRL INSTANCE DOCUMENT",
        document: "aapl-20240928.xml",
        document_type: "EX-101.INS",
        url: "https://example.com/xbrl.xml"
      )
      homepage = instance_double(Edgar::FilingHomepage,
                                 xbrl_document: doc_seq1,
                                 attachments: Edgar::Attachments.new([doc_seq1]),
                                 documents: [],
                                 datafiles: [],
                                 url: "",
                                 period_of_report: nil,
                                 filers: [])
      allow(filing).to receive(:homepage).and_return(homepage)

      xbrl_xml = <<~XML
        <?xml version="1.0" encoding="UTF-8"?>
        <xbrl xmlns="http://www.xbrl.org/2003/instance"
              xmlns:us-gaap="http://fasb.org/us-gaap/2024">
          <context id="c1">
            <entity><identifier scheme="http://www.sec.gov/CIK">0000320193</identifier></entity>
            <period>
              <startDate>2023-09-30</startDate>
              <endDate>2024-09-28</endDate>
            </period>
          </context>
          <context id="c2">
            <entity><identifier scheme="http://www.sec.gov/CIK">0000320193</identifier></entity>
            <period><instant>2024-09-28</instant></period>
          </context>
          <unit id="USD"><measure>iso4217:USD</measure></unit>
          <us-gaap:Revenues contextRef="c1" unitRef="USD">391035000000</us-gaap:Revenues>
          <us-gaap:NetIncomeLoss contextRef="c1" unitRef="USD">93736000000</us-gaap:NetIncomeLoss>
          <us-gaap:Assets contextRef="c2" unitRef="USD">354998000000</us-gaap:Assets>
        </xbrl>
      XML
      stub_request(:get, "https://example.com/xbrl.xml")
        .to_return(status: 200, body: xbrl_xml)

      result = described_class.extract(filing)
      expect(result).to be_a(described_class)
      expect(result.available?).to be true
      expect(result.get_revenue).to eq(391_035_000_000)
      expect(result.get_net_income).to eq(93_736_000_000)
      expect(result.get_total_assets).to eq(354_998_000_000)
    end

    it "filters to annual periods for 10-K filing" do
      q_xml = <<~XML
        <?xml version="1.0" encoding="UTF-8"?>
        <xbrl xmlns="http://www.xbrl.org/2003/instance"
              xmlns:us-gaap="http://fasb.org/us-gaap/2024">
          <context id="c_annual">
            <entity><identifier scheme="http://www.sec.gov/CIK">0000320193</identifier></entity>
            <period><startDate>2023-09-30</startDate><endDate>2024-09-28</endDate></period>
          </context>
          <context id="c_q">
            <entity><identifier scheme="http://www.sec.gov/CIK">0000320193</identifier></entity>
            <period><startDate>2024-07-01</startDate><endDate>2024-09-28</endDate></period>
          </context>
          <unit id="USD"><measure>iso4217:USD</measure></unit>
          <us-gaap:Revenues contextRef="c_annual" unitRef="USD">391035000000</us-gaap:Revenues>
          <us-gaap:Revenues contextRef="c_q" unitRef="USD">94930000000</us-gaap:Revenues>
        </xbrl>
      XML
      stub_request(:get, "https://example.com/xbrl2.xml")
        .to_return(status: 200, body: q_xml)

      doc = Edgar::Attachment.new(
        sequence_number: 1, description: "XBRL",
        document: "inst.xml", document_type: "EX-101.INS",
        url: "https://example.com/xbrl2.xml"
      )
      homepage = instance_double(Edgar::FilingHomepage,
                                 xbrl_document: doc,
                                 attachments: Edgar::Attachments.new([doc]),
                                 documents: [], datafiles: [],
                                 url: "", period_of_report: nil, filers: [])
      allow(filing).to receive(:homepage).and_return(homepage)

      result = described_class.extract(filing)
      expect(result.available?).to be true
      expect(result.get_revenue).to eq(391_035_000_000)
    end

    it "returns Financials even when facts request errors (fallback path)" do
      stub_request(:get, Edgar::Config.company_facts_url(filing.cik)).to_timeout
      result = described_class.extract(filing)
      expect(result).to be_a(described_class)
      expect(result.available?).to be false
    end

    it "returns nil when construction fails" do
      allow(Edgar::EntityFacts).to receive(:new).and_raise(StandardError.new("boom"))
      expect(described_class.extract(filing)).to be_nil
    end
  end
end
