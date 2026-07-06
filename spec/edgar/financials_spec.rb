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
      expect(financials.get_revenue.first["val"]).to eq(391_035_000_000)
    end

    it "delegates get_net_income" do
      expect(financials.get_net_income.first["val"]).to eq(93_736_000_000)
    end

    it "delegates get_currency_symbol" do
      expect(financials.get_currency_symbol).to eq("USD")
    end

    it "delegates get_financial_metrics" do
      metrics = financials.get_financial_metrics
      expect(metrics[:revenue]).to eq(391_035_000_000)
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
end
