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
      expect(financials.get_currency_symbol).to eq("USD")
    end

    it "delegates get_financial_metrics" do
      metrics = financials.get_financial_metrics
      expect(metrics[:revenue]).to eq(391_035_000_000)
    end

    it "get_revenue with limit: returns array" do
      expect(financials.get_revenue(limit: 1)).to be_an(Array)
    end
  end

  describe "delegated accessors returning nil" do
    %i[get_operating_income get_total_liabilities get_stockholders_equity
       get_operating_cash_flow get_gross_profit get_earnings_per_share
       get_current_assets get_current_liabilities get_capital_expenditures
       get_shares_outstanding_basic get_shares_outstanding_diluted
       get_total_assets get_free_cash_flow].each do |method|
      it "##{method}" do
        expect(financials.public_send(method)).to be_nil
      end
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
