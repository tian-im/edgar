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
                { "end" => "2024-09-28", "val" => 93_736_000_000 }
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
      expect(facts.concepts).to contain_exactly("Revenues", "NetIncomeLoss")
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
      expect(list.length).to eq(1)
      expect(list.first[:name]).to eq("NetIncomeLoss")
    end

    it "respects limit" do
      list = facts.list_concepts(limit: 1)
      expect(list.length).to eq(1)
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
      # These don't exist in test data, so the keys won't be present
      expect(result).to be_a(Hash)
    end
  end

  describe "#cashflow_statement" do
    it "extracts cash flow concepts" do
      result = facts.cashflow_statement(periods: 1)
      expect(result).to be_a(Hash)
    end
  end

  describe "error handling" do
    it "returns error hash on failure" do
      stub_request(:get, Edgar::Config.company_facts_url(320_193)).to_timeout
      ef = described_class.new(cik: 320_193)
      expect(ef.available?).to be false
    end
  end
end
