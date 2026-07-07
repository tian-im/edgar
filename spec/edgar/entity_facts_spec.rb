# frozen_string_literal: true

RSpec.describe Edgar::EntityFacts do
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
                { "end" => "2024-09-28", "val" => 93_736_000_000 },
                { "end" => "2023-09-30", "val" => 96_995_000_000 }
              ]
            }
          },
          "GrossProfit" => {
            "label" => "Gross Profit",
            "units" => {
              "USD" => [
                { "end" => "2024-09-28", "val" => 183_000_000_000 }
              ]
            }
          },
          "OperatingIncomeLoss" => {
            "label" => "Operating Income (Loss)",
            "units" => {
              "USD" => [
                { "end" => "2024-09-28", "val" => 120_000_000_000 },
                { "end" => "2023-09-30", "val" => 114_000_000_000 }
              ]
            }
          },
          "Assets" => {
            "label" => "Assets",
            "units" => {
              "USD" => [
                { "end" => "2024-09-28", "val" => 350_000_000_000 }
              ]
            }
          },
          "Liabilities" => {
            "label" => "Liabilities",
            "units" => {
              "USD" => [
                { "end" => "2024-09-28", "val" => 250_000_000_000 }
              ]
            }
          },
          "StockholdersEquity" => {
            "label" => "Stockholders Equity",
            "units" => {
              "USD" => [
                { "end" => "2024-09-28", "val" => 100_000_000_000 }
              ]
            }
          },
          "NetCashProvidedByUsedInOperatingActivities" => {
            "label" => "Net Cash Provided by Operating Activities",
            "units" => {
              "USD" => [
                { "end" => "2024-09-28", "val" => 110_000_000_000 }
              ]
            }
          },
          "PaymentsToAcquirePropertyPlantAndEquipment" => {
            "label" => "Payments to Acquire PP&E",
            "units" => {
              "USD" => [
                { "end" => "2024-09-28", "val" => -10_000_000_000 }
              ]
            }
          },
          "EarningsPerShareDiluted" => {
            "label" => "Earnings Per Share, Diluted",
            "units" => {
              "USD" => [
                { "end" => "2024-09-28", "val" => 6.5 }
              ]
            }
          }
        },
        "dei" => {
          "EntityCommonStockSharesOutstanding" => {
            "label" => "Entity Common Stock, Shares Outstanding",
            "units" => {
              "shares" => [
                { "end" => "2024-10-31", "val" => 15_116_976_000 }
              ]
            }
          }
        }
      }
    }
  end

  subject(:facts) { described_class.new(cik: 320_193) }

  before do
    stub_sec_json(Edgar::Config.company_facts_url(320_193), facts_data)
  end

  describe "#available?" do
    it "returns true when facts are present" do
      expect(facts.available?).to be true
    end

    it "returns false when no facts key" do
      stub_sec_json(Edgar::Config.company_facts_url(320_193), {})
      expect(facts.available?).to be false
    end
  end

  describe "#us_gaap" do
    it "returns us-gaap facts" do
      expect(facts.us_gaap).to have_key("Revenues")
    end

    it "returns empty hash when missing" do
      stub_sec_json(Edgar::Config.company_facts_url(320_193), { "facts" => {} })
      expect(facts.us_gaap).to eq({})
    end
  end

  describe "#ifrs_full" do
    it "returns empty hash when not present" do
      expect(facts.ifrs_full).to eq({})
    end
  end

  describe "#dei" do
    it "returns dei facts" do
      expect(facts.dei).to have_key("EntityCommonStockSharesOutstanding")
    end
  end

  describe "#concepts" do
    it "returns combined us-gaap and ifrs-full concept names" do
      expect(facts.concepts.length).to be > 0
      expect(facts.concepts).to include("Revenues", "NetIncomeLoss")
    end
  end

  describe "#concept" do
    it "finds concept in us-gaap" do
      c = facts.concept("Revenues")
      expect(c["label"]).to eq("Revenues")
    end

    it "finds concept in dei" do
      c = facts.concept("EntityCommonStockSharesOutstanding")
      expect(c).not_to be_nil
    end

    it "returns nil for unknown concept" do
      expect(facts.concept("Bogus")).to be_nil
    end
  end

  describe "#concept_values" do
    it "returns sorted values, most recent first" do
      values = facts.concept_values("Revenues")
      expect(values.length).to eq(2)
      expect(values.first["end"]).to eq("2024-09-28")
    end

    it "respects limit" do
      values = facts.concept_values("Revenues", limit: 1)
      expect(values.length).to eq(1)
    end

    it "returns empty array for unknown concept" do
      expect(facts.concept_values("Bogus")).to eq([])
    end

    it "returns empty array if no units" do
      c = facts.concept("Revenues")
      c.delete("units")
      expect(facts.concept_values("Revenues")).to eq([])
    end
  end

  describe "#list_concepts" do
    it "returns all us-gaap concept names and labels" do
      list = facts.list_concepts
      expect(list).to include({ name: "Revenues", label: "Revenues" })
    end

    it "filters by search string" do
      list = facts.list_concepts(search: "Revenue")
      expect(list.length).to eq(1)
      expect(list.first[:name]).to eq("Revenues")
    end

    it "filters by search on label" do
      list = facts.list_concepts(search: "Loss")
      expect(list.length).to be >= 1
      names = list.map { |c| c[:name] }
      expect(names).to include("NetIncomeLoss")
    end

    it "respects limit" do
      list = facts.list_concepts(limit: 1)
      expect(list.length).to eq(1)
    end

    it "filters by statement type" do
      list = facts.list_concepts(statement: "CashFlowStatement")
      expect(list).to be_an(Array)
      expect(list.map { |c| c[:name] }).to include("NetCashProvidedByUsedInOperatingActivities")
    end

    it "returns empty for statement with no matches" do
      list = facts.list_concepts(statement: "StatementOfEquity")
      expect(list).to be_an(Array)
    end

    it "combines search and statement filter" do
      list = facts.list_concepts(search: "Revenue", statement: "IncomeStatement")
      expect(list).to be_an(Array)
    end

    it "handles unknown statement gracefully" do
      list = facts.list_concepts(statement: "UnknownStatement")
      expect(list).to eq([])
    end
  end

  describe "#income_statement" do
    it "extracts income statement concepts" do
      result = facts.income_statement(periods: 1)
      expect(result).to have_key("Revenues")
      expect(result).to have_key("NetIncomeLoss")
    end
  end

  describe "#balance_sheet" do
    it "extracts balance sheet concepts" do
      result = facts.balance_sheet(periods: 1)
      expect(result).to have_key("Assets")
    end
  end

  describe "#cashflow_statement" do
    it "extracts cash flow concepts" do
      result = facts.cashflow_statement(periods: 1)
      expect(result).to have_key("NetCashProvidedByUsedInOperatingActivities")
    end
  end

  describe "standardized financial accessors" do
    describe "#get_revenue" do
      it "returns revenue value as float" do
        v = facts.get_revenue
        expect(v).to be_a(Numeric)
        expect(v).to eq(391_035_000_000)
      end

      it "returns nil when missing" do
        stub_sec_json(Edgar::Config.company_facts_url(320_193), { "facts" => { "us-gaap" => {} } })
        ef = described_class.new(cik: 320_193)
        expect(ef.get_revenue).to be_nil
      end

      it "returns array with limit: keyword" do
        v = facts.get_revenue(limit: 1)
        expect(v).to be_an(Array)
        expect(v.first["val"]).to eq(391_035_000_000)
      end
    end

    describe "#get_net_income" do
      it "returns net income value as float" do
        v = facts.get_net_income
        expect(v).to be_a(Numeric)
        expect(v).to eq(93_736_000_000)
      end

      it "returns nil when missing" do
        stub_sec_json(Edgar::Config.company_facts_url(320_193), { "facts" => { "us-gaap" => {} } })
        expect(described_class.new(cik: 320_193).get_net_income).to be_nil
      end
    end

    describe "#get_operating_income" do
      it "returns operating income value as float" do
        v = facts.get_operating_income
        expect(v).to be_a(Numeric)
        expect(v).to eq(120_000_000_000)
      end
    end

    describe "#get_total_assets" do
      it "returns total assets as float" do
        v = facts.get_total_assets
        expect(v).to be_a(Numeric)
        expect(v).to eq(350_000_000_000)
      end
    end

    describe "#get_total_liabilities" do
      it "returns total liabilities as float" do
        v = facts.get_total_liabilities
        expect(v).to be_a(Numeric)
        expect(v).to eq(250_000_000_000)
      end
    end

    describe "#get_stockholders_equity" do
      it "returns stockholders equity as float" do
        v = facts.get_stockholders_equity
        expect(v).to be_a(Numeric)
        expect(v).to eq(100_000_000_000)
      end
    end

    describe "#get_operating_cash_flow" do
      it "returns operating cash flow as float" do
        v = facts.get_operating_cash_flow
        expect(v).to be_a(Numeric)
        expect(v).to eq(110_000_000_000)
      end
    end

    describe "#get_free_cash_flow" do
      it "calculates FCF from operating CF + capex" do
        v = facts.get_free_cash_flow
        expect(v).to be_a(Numeric)
        expect(v).to eq(100_000_000_000)
      end

      it "returns nil when missing capex" do
        stub_sec_json(Edgar::Config.company_facts_url(320_193), {
                        "facts" => {
                          "us-gaap" => {
                            "NetCashProvidedByUsedInOperatingActivities" => {
                              "label" => "Op CF", "units" => { "USD" => [{ "end" => "2024-09-28", "val" => 100 }] }
                            }
                          }
                        }
                      })
        expect(described_class.new(cik: 320_193).get_free_cash_flow).to be_nil
      end
    end

    describe "#get_gross_profit" do
      it "returns gross profit as float" do
        v = facts.get_gross_profit
        expect(v).to be_a(Numeric)
        expect(v).to eq(183_000_000_000)
      end
    end

    describe "#get_earnings_per_share" do
      it "returns diluted EPS as float" do
        v = facts.get_earnings_per_share
        expect(v).to be_a(Numeric)
        expect(v).to eq(6.5)
      end
    end

    describe "#get_current_assets" do
      it "returns current assets" do
        stub_sec_json(Edgar::Config.company_facts_url(320_193), {
                        "facts" => { "us-gaap" => { "AssetsCurrent" => { "label" => "Current Assets", "units" => { "USD" => [{ "end" => "2024-09-28", "val" => 150_000_000_000 }] } } } }
                      })
        ef = described_class.new(cik: 320_193)
        expect(ef.get_current_assets).to eq(150_000_000_000)
      end

      it "returns nil when missing" do
        expect(facts.get_current_assets).to be_nil
      end
    end

    describe "#get_current_liabilities" do
      it "returns nil when missing" do
        expect(facts.get_current_liabilities).to be_nil
      end
    end

    describe "#get_capital_expenditures" do
      it "returns capex" do
        v = facts.get_capital_expenditures
        expect(v).to eq(-10_000_000_000)
      end
    end

    describe "#get_shares_outstanding_basic" do
      it "returns shares from dei" do
        v = facts.get_shares_outstanding_basic
        expect(v).to eq(15_116_976_000)
      end
    end

    describe "#get_shares_outstanding_diluted" do
      it "returns nil when missing" do
        expect(facts.get_shares_outstanding_diluted).to be_nil
      end
    end

    describe "#get_currency_symbol" do
      it "returns USD" do
        expect(facts.get_currency_symbol).to eq("USD")
      end

      it "returns nil when no facts" do
        stub_sec_json(Edgar::Config.company_facts_url(320_193), { "facts" => { "us-gaap" => {} } })
        ef = described_class.new(cik: 320_193)
        expect(ef.get_currency_symbol).to be_nil
      end
    end

    describe "#get_financial_metrics" do
      it "returns hash of metrics" do
        metrics = facts.get_financial_metrics
        expect(metrics).to be_a(Hash)
        expect(metrics[:revenue]).to eq(391_035_000_000)
        expect(metrics[:net_income]).to eq(93_736_000_000)
      end
    end
  end

  describe "TTM calculations" do
    describe "#ttm" do
      it "returns nil for annual-only data without start dates (needs 4 quarterly periods)" do
        result = facts.ttm("Revenues")
        expect(result).to be_nil
      end

      it "returns nil with insufficient data" do
        result = facts.ttm("GrossProfit")
        expect(result).to be_nil
      end
    end

    describe "#ttm_revenue" do
      it "returns nil without quarterly data" do
        expect(facts.ttm_revenue).to be_nil
      end
    end

    describe "#ttm_net_income" do
      it "returns nil without quarterly data" do
        expect(facts.ttm_net_income).to be_nil
      end
    end

    describe "#ttm_operating_income" do
      it "returns nil without quarterly data" do
        expect(facts.ttm_operating_income).to be_nil
      end
    end

    describe "TTM with fp/fy quarterly data" do
      let(:fp_ttm_data) do
        { "facts" => { "us-gaap" => {
          "RevenueFromContractWithCustomerExcludingAssessedTax" => {
            "label" => "Revenue", "units" => { "USD" => [
              { "end" => "2025-09-27", "val" => 391_000_000_000, "fy" => 2025, "fp" => "FY", "start" => "2024-09-28" },
              { "end" => "2025-06-28", "val" => 85_000_000_000, "fy" => 2025, "fp" => "Q3", "start" => "2025-03-29" },
              { "end" => "2025-03-29", "val" => 90_000_000_000, "fy" => 2025, "fp" => "Q2", "start" => "2024-12-28" },
              { "end" => "2024-12-28", "val" => 110_000_000_000, "fy" => 2025, "fp" => "Q1", "start" => "2024-09-28" },
              { "end" => "2024-09-28", "val" => 100_000_000_000, "fy" => 2024, "fp" => "Q4", "start" => "2024-06-29" },
              { "end" => "2024-06-29", "val" => 95_000_000_000, "fy" => 2024, "fp" => "Q3", "start" => "2024-03-30" }
            ] }
          },
          "NetIncomeLoss" => {
            "label" => "Net Income", "units" => { "USD" => [
              { "end" => "2025-09-27", "val" => 95_000_000_000, "fy" => 2025, "fp" => "FY" },
              { "end" => "2025-06-28", "val" => 21_000_000_000, "fy" => 2025, "fp" => "Q3" },
              { "end" => "2025-03-29", "val" => 22_000_000_000, "fy" => 2025, "fp" => "Q2" },
              { "end" => "2024-12-28", "val" => 30_000_000_000, "fy" => 2025, "fp" => "Q1" }
            ] }
          },
          "GrossProfit" => {
            "label" => "Gross Profit", "units" => { "USD" => [
              { "end" => "2025-09-27", "val" => 180_000_000_000, "fy" => 2025, "fp" => "FY" }
            ] }
          }
        } } }
      end

      subject(:fp_facts) { described_class.new(cik: 999_888) }

      before do
        stub_sec_json(Edgar::Config.company_facts_url(999_888), fp_ttm_data)
      end

      it "sums 4 most recent quarters for TTM (deriving Q4 from FY)" do
        result = fp_facts.ttm("RevenueFromContractWithCustomerExcludingAssessedTax")
        expect(result).to be_a(Hash)
        expect(result).to have_key("val")
        # Q1(110B) + Q2(90B) + Q3(85B) + derived_Q4(391B-285B=106B) = 391B
        expect(result["val"]).to eq(391_000_000_000)
        expect(result["end"]).to eq("2025-09-27")
      end

      it "returns nil when fewer than 4 quarters" do
        result = fp_facts.ttm("NetIncomeLoss")
        expect(result).to be_nil
      end

      it "returns nil when only one annual fact with fp" do
        result = fp_facts.ttm("GrossProfit")
        expect(result).to be_nil
      end

      it "returns nil for annual-only data without quarterly periods" do
        data_2annual = { "facts" => { "us-gaap" => {
          "TestConcept" => {
            "label" => "Test", "units" => { "USD" => [
              { "end" => "2025-09-27", "val" => 500, "fy" => 2025, "fp" => "FY" },
              { "end" => "2024-09-28", "val" => 400, "fy" => 2024, "fp" => "FY" }
            ] }
          }
        } } }
        stub_sec_json(Edgar::Config.company_facts_url(999_888), data_2annual)
        ef = described_class.new(cik: 999_888)
        expect(ef.ttm("TestConcept")).to be_nil
      end
    end

    describe "TTM edge cases" do
      it "returns nil for values with invalid date strings" do
        data = { "facts" => { "us-gaap" => {
          "TestConcept" => { "label" => "Test", "units" => { "USD" => [
            { "end" => "not-a-date", "start" => "also-bad", "val" => 100 }
          ] } }
        } } }
        stub_sec_json(Edgar::Config.company_facts_url(777_777), data)
        ef = described_class.new(cik: 777_777)
        expect(ef.ttm("TestConcept")).to be_nil
      end

      it "returns nil for values without start dates or fp fields" do
        non_annual = {
          "facts" => {
            "us-gaap" => {
              "Revenues" => {
                "label" => "Revenues",
                "units" => { "USD" => [
                  { "end" => "2024-09-28", "val" => 100 },
                  { "end" => "2024-06-29", "val" => 90 }
                ] }
              }
            }
          }
        }
        stub_sec_json(Edgar::Config.company_facts_url(320_193), non_annual)
        ef = described_class.new(cik: 320_193)
        expect(ef.ttm("Revenues")).to be_nil
      end

      it "returns nil for instant facts without start dates" do
        stub_sec_json(Edgar::Config.company_facts_url(320_193), {
                        "facts" => {
                          "us-gaap" => {
                            "Assets" => {
                              "label" => "Assets",
                              "units" => { "USD" => [
                                { "end" => "2024-09-28", "val" => 350 },
                                { "end" => "2022-09-30", "val" => 300 }
                              ] }
                            }
                          }
                        }
                      })
        ef = described_class.new(cik: 320_193)
        expect(ef.ttm("Assets")).to be_nil
      end

      it "derives Q2 from YTD_6M minus Q1" do
        data = { "facts" => { "us-gaap" => {
          "TestConcept" => { "label" => "Test", "units" => { "USD" => [
            { "end" => "2025-12-27", "val" => 140_000_000_000, "fp" => "Q1", "start" => "2025-09-28" },
            { "end" => "2025-12-27", "val" => 260_000_000_000, "fp" => "Q2", "start" => "2025-09-28" }
          ] } }
        } } }
        stub_sec_json(Edgar::Config.company_facts_url(111_111), data)
        ef = described_class.new(cik: 111_111)
        # 260B (YTD_6M) - 140B (Q1) = 120B derived Q2; need 4 quarters for TTM
        # Without enough quarters, returns nil
        expect(ef.ttm("TestConcept")).to be_nil
      end

      it "derives Q4 from FY minus YTD_9M" do
        data = { "facts" => { "us-gaap" => {
          "TestConcept" => { "label" => "Test", "units" => { "USD" => [
            { "end" => "2025-09-27", "val" => 400_000_000_000, "fp" => "FY", "start" => "2024-09-28" },
            { "end" => "2025-06-28", "val" => 300_000_000_000, "fp" => "Q3", "start" => "2024-09-28" },
            { "end" => "2025-03-29", "val" => 200_000_000_000, "fp" => "Q2", "start" => "2024-09-28" },
            { "end" => "2024-12-28", "val" => 100_000_000_000, "fp" => "Q1", "start" => "2024-09-28" }
          ] } }
        } } }
        stub_sec_json(Edgar::Config.company_facts_url(222_222), data)
        ef = described_class.new(cik: 222_222)
        result = ef.ttm("TestConcept")

        # Q1(100B) is QUARTER(91d), YTD_6M Q2(200B, 182d), YTD_9M Q3(300B, 273d), FY(400B, 364d)
        # Q2 = 200B - 100B = 100B, Q3 = 300B - 200B = 100B, Q4 = 400B - 300B = 100B
        # Last 4: Q1(100B) + derived Q2(100B) + derived Q3(100B) + derived Q4(100B) = 400B
        expect(result).to be_a(Hash)
        expect(result["val"]).to eq(400_000_000_000)
        expect(result["end"]).to eq("2025-09-27")
      end

      it "deduplicates by period_end preferring periodic forms" do
        data = { "facts" => { "us-gaap" => {
          "TestConcept" => { "label" => "Test", "units" => { "USD" => [
            { "end" => "2025-06-28", "val" => 80_000_000_000, "fp" => "Q3", "start" => "2025-03-29", "form" => "10-Q", "filed" => "2025-08-01" },
            { "end" => "2025-06-28", "val" => 85_000_000_000, "fp" => "Q3", "start" => "2025-03-29", "form" => "10-Q/A", "filed" => "2025-08-15" },
            { "end" => "2025-03-29", "val" => 90_000_000_000, "fp" => "Q2", "start" => "2024-12-28", "form" => "10-Q", "filed" => "2025-05-01" },
            { "end" => "2024-12-28", "val" => 100_000_000_000, "fp" => "Q1", "start" => "2024-09-28", "form" => "10-Q", "filed" => "2025-02-01" },
            # Annual for derivation
            { "end" => "2025-09-27", "val" => 365_000_000_000, "fp" => "FY", "start" => "2024-09-28", "form" => "10-K", "filed" => "2025-10-31" },
            { "end" => "2025-06-28", "val" => 270_000_000_000, "fp" => "Q3", "start" => "2024-09-28", "form" => "10-Q", "filed" => "2025-08-01" }
          ] } }
        } } }
        stub_sec_json(Edgar::Config.company_facts_url(333_333), data)
        ef = described_class.new(cik: 333_333)
        result = ef.ttm("TestConcept")
        # Q1(100B) + Q2(90B) + deduped_Q3(85B, from 10-Q/A) + derived Q4(365-270=95B) = 370B
        expect(result).to be_a(Hash)
        expect(result["val"]).to eq(370_000_000_000)
      end

      it "skips negative derived values and returns nil when insufficient quarters" do
        # YTD_6M < Q1 → negative Q2 → skip
        data = { "facts" => { "us-gaap" => {
          "TestConcept" => { "label" => "Test", "units" => { "USD" => [
            { "end" => "2025-12-27", "val" => 100_000_000_000, "fp" => "Q1", "start" => "2025-09-28" },
            { "end" => "2025-12-27", "val" => 50_000_000_000, "fp" => "Q2", "start" => "2025-09-28" }
          ] } }
        } } }
        stub_sec_json(Edgar::Config.company_facts_url(444_444), data)
        ef = described_class.new(cik: 444_444)
        expect(ef.ttm("TestConcept")).to be_nil
      end

      it "uses fp-based fallback for values with fp but no start dates" do
        data = { "facts" => { "us-gaap" => {
          "TestConcept" => { "label" => "Test", "units" => { "USD" => [
            { "end" => "2025-09-27", "val" => 85_000_000_000, "fp" => "Q4", "fy" => 2025 },
            { "end" => "2025-06-28", "val" => 90_000_000_000, "fp" => "Q3", "fy" => 2025 },
            { "end" => "2025-03-29", "val" => 95_000_000_000, "fp" => "Q2", "fy" => 2025 },
            { "end" => "2024-12-28", "val" => 100_000_000_000, "fp" => "Q1", "fy" => 2025 }
          ] } }
        } } }
        stub_sec_json(Edgar::Config.company_facts_url(555_555), data)
        ef = described_class.new(cik: 555_555)
        result = ef.ttm("TestConcept")
        expect(result).to be_a(Hash)
        expect(result["val"]).to eq(370_000_000_000)
        expect(result["end"]).to eq("2025-09-27")
      end

      it "derives Q4 from FY minus Q1Q2Q3 when no YTD_9M exists" do
        data = { "facts" => { "us-gaap" => {
          "TestConcept" => { "label" => "Test", "units" => { "USD" => [
            { "end" => "2026-01-31", "val" => 500_000_000_000, "fp" => "FY", "start" => "2025-02-01" },
            { "end" => "2025-10-31", "val" => 30_000_000_000, "fp" => "Q3", "start" => "2025-08-01" },
            { "end" => "2025-07-31", "val" => 20_000_000_000, "fp" => "Q2", "start" => "2025-05-01" },
            { "end" => "2025-04-30", "val" => 10_000_000_000, "fp" => "Q1", "start" => "2025-02-01" },
            { "end" => "2025-01-31", "val" => 400_000_000_000, "fp" => "FY", "start" => "2024-02-01" },
            { "end" => "2024-10-31", "val" => 25_000_000_000, "fp" => "Q3", "start" => "2024-08-01" },
            { "end" => "2024-07-31", "val" => 15_000_000_000, "fp" => "Q2", "start" => "2024-05-01" },
            { "end" => "2024-04-30", "val" => 5_000_000_000, "fp" => "Q1", "start" => "2024-02-01" }
          ] } }
        } } }
        stub_sec_json(Edgar::Config.company_facts_url(666_666), data)
        ef = described_class.new(cik: 666_666)
        result = ef.ttm("TestConcept")
        # FY2026(500B) - Q1(10B) - Q2(20B) - Q3(30B) = Q4(440B)
        # Last 4 quarters: Q1(10B, Apr25) + Q2(20B, Jul25) + Q3(30B, Oct25) + derived Q4(440B, Jan26) = 500B
        expect(result).to be_a(Hash)
        expect(result["val"]).to eq(500_000_000_000)
      end
    end
  end

  describe "error handling" do
    it "returns error hash on failure" do
      stub_request(:get, Edgar::Config.company_facts_url(320_193)).to_timeout
      ef = described_class.new(cik: 320_193)
      expect(ef.available?).to be false
    end
  end

  describe "comprehensive branch coverage" do
    let(:fp_facts_data) do
      # Data with fp/fy keys for testing annual filtering
      { "facts" => { "us-gaap" => {
        "RevenueFromContractWithCustomerExcludingAssessedTax" => {
          "label" => "Revenue", "units" => { "USD" => [
            { "end" => "2024-09-28", "val" => 391_035_000_000, "fy" => 2024, "fp" => "FY", "start" => "2023-09-30" },
            { "end" => "2024-06-29", "val" => 200_000_000_000, "fy" => 2024, "fp" => "Q3", "start" => "2024-04-01" }
          ] }
        },
        "NetIncomeLoss" => { "label" => "Net Income", "units" => { "USD" => [
          { "end" => "2024-09-28", "val" => 93_736_000_000, "fy" => 2024, "fp" => "FY" }
        ] } },
        "OperatingIncomeLoss" => { "label" => "Op Income", "units" => { "USD" => [
          { "end" => "2024-09-28", "val" => 120_000_000_000, "fy" => 2024, "fp" => "FY" }
        ] } },
        "Assets" => { "label" => "Assets", "units" => { "USD" => [
          { "end" => "2024-09-28", "val" => 350_000_000_000 }
        ] } },
        "Liabilities" => { "label" => "Liabilities", "units" => { "USD" => [
          { "end" => "2024-09-28", "val" => 250_000_000_000 }
        ] } },
        "StockholdersEquity" => { "label" => "Equity", "units" => { "USD" => [
          { "end" => "2024-09-28", "val" => 100_000_000_000 }
        ] } },
        "NetCashProvidedByUsedInOperatingActivities" => { "label" => "Op CF", "units" => { "USD" => [
          { "end" => "2024-09-28", "val" => 110_000_000_000, "fy" => 2024, "fp" => "FY" }
        ] } },
        "PaymentsToAcquirePropertyPlantAndEquipment" => { "label" => "Capex", "units" => { "USD" => [
          { "end" => "2024-09-28", "val" => -10_000_000_000, "fy" => 2024, "fp" => "FY" }
        ] } },
        "GrossProfit" => { "label" => "Gross Profit", "units" => { "USD" => [
          { "end" => "2024-09-28", "val" => 183_000_000_000, "fy" => 2024, "fp" => "FY" }
        ] } },
        "EarningsPerShareDiluted" => { "label" => "EPS Diluted", "units" => { "USD" => [
          { "end" => "2024-09-28", "val" => 6.5, "fy" => 2024, "fp" => "FY" }
        ] } },
        "EarningsPerShareBasic" => { "label" => "EPS Basic", "units" => { "USD" => [
          { "end" => "2024-09-28", "val" => 6.6, "fy" => 2024, "fp" => "FY" }
        ] } }
      } } }
    end

    subject(:fp_facts) { described_class.new(cik: 999_999) }

    before do
      stub_sec_json(Edgar::Config.company_facts_url(999_999), fp_facts_data)
    end

    it "get_* methods return arrays with limit:" do
      %i[get_net_income get_operating_income get_total_assets
         get_total_liabilities get_stockholders_equity get_operating_cash_flow
         get_gross_profit get_earnings_per_share].each do |meth|
        result = fp_facts.public_send(meth, limit: 1)
        expect(result).to be_an(Array), "#{meth}(limit: 1) should be Array"
        expect(result.first).to have_key("val")
      end
    end

    it "get_revenue(limit: 1) with fp data returns array" do
      result = fp_facts.get_revenue(limit: 1)
      expect(result).to be_an(Array)
      expect(result.first["val"]).to eq(391_035_000_000)
    end

    it "get_free_cash_flow with limit: returns array" do
      result = fp_facts.get_free_cash_flow(limit: 1)
      expect(result).to be_an(Array)
      expect(result.first["val"]).to eq(100_000_000_000)
    end

    it "get_current_assets(limit: 1) returns nil when missing" do
      expect(fp_facts.get_current_assets(limit: 1)).to be_nil
    end

    it "get_current_liabilities(limit: 1) returns nil when missing" do
      expect(fp_facts.get_current_liabilities(limit: 1)).to be_nil
    end

    it "get_capital_expenditures(limit: 1) returns array" do
      result = fp_facts.get_capital_expenditures(limit: 1)
      expect(result).to be_an(Array)
      expect(result.first["val"]).to eq(-10_000_000_000)
    end

    it "get_shares_outstanding_basic(limit: 1) returns nil when missing" do
      expect(fp_facts.get_shares_outstanding_basic(limit: 1)).to be_nil
    end

    it "get_shares_outstanding_diluted(limit: 1) returns nil when missing" do
      expect(fp_facts.get_shares_outstanding_diluted(limit: 1)).to be_nil
    end

    it "get_shareholders_equity alias returns same as get_stockholders_equity" do
      expect(fp_facts.get_shareholders_equity).to eq(fp_facts.get_stockholders_equity)
    end

    it "get_revenue(period: '2024-FY') filters to specific period" do
      expect(fp_facts.get_revenue(period: "2024-FY")).to eq(391_035_000_000)
    end

    it "get_revenue(annual: false) returns most recent fact" do
      expect(fp_facts.get_revenue(annual: false)).to eq(391_035_000_000)
    end

    it "get_revenue(period: '2024-Q3') returns quarterly value" do
      expect(fp_facts.get_revenue(period: "2024-Q3")).to eq(200_000_000_000)
    end
  end
end
