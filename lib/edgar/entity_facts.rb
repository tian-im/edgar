# frozen_string_literal: true

module Edgar
  # XBRL financial facts (US-GAAP, IFRS, DEI) for a CIK entity.
  class EntityFacts
    attr_reader :cik, :raw

    def initialize(cik:)
      @cik = cik.to_i
      @raw = fetch_facts
    end

    def available?
      @raw.key?("facts")
    end

    def us_gaap
      @raw.dig("facts", "us-gaap") || {}
    end

    def ifrs_full
      @raw.dig("facts", "ifrs-full") || {}
    end

    def dei
      @raw.dig("facts", "dei") || {}
    end

    def concepts
      us_gaap.keys + ifrs_full.keys
    end

    def concept(name)
      us_gaap[name] || ifrs_full[name] || dei[name]
    end

    def concept_values(name, limit: nil)
      c = concept(name)
      return [] unless c

      units = c["units"]
      return [] unless units

      values = units.values.flatten
      values = values.sort_by { |v| v["end"] || v["start"] || "" }
      values = values.reverse
      values = values.first(limit) if limit
      values
    end

    def list_concepts(search: nil, _statement: nil, limit: nil)
      result = us_gaap.keys.map { |k| { name: k, label: us_gaap[k]["label"] } }

      if search
        search_down = search.downcase
        result = result.select do |c|
          c[:name].downcase.include?(search_down) ||
            c[:label]&.downcase&.include?(search_down)
        end
      end

      result = result.first(limit) if limit
      result
    end

    def income_statement(periods: 4)
      concepts = %w[Revenues Revenue CostOfGoodsAndServicesSold
                    GrossProfit OperatingExpenses
                    OperatingIncomeLoss
                    IncomeLossFromContinuingOperationsBeforeIncomeTaxExpenseBenefit
                    IncomeTaxExpenseBenefit
                    NetIncomeLoss]
      extract_statement(concepts, periods)
    end

    def balance_sheet(periods: 4)
      concepts = %w[Assets CurrentAssets CashAndCashEquivalentsAtCarryingValue
                    AccountsReceivableNetCurrent
                    PropertyPlantAndEquipmentNet
                    AssetsCurrent LiabilitiesCurrent
                    LongTermDebtCurrent Liabilities
                    StockholdersEquity]
      extract_statement(concepts, periods)
    end

    def cashflow_statement(periods: 4)
      concepts = %w[NetCashProvidedByUsedInOperatingActivities
                    NetCashProvidedByUsedInInvestingActivities
                    NetCashProvidedByUsedInFinancingActivities
                    CashAndCashEquivalentsPeriodIncreaseDecrease]
      extract_statement(concepts, periods)
    end

    # Standardized financial accessors

    def get_revenue(limit: 1)
      revenue_concepts = %w[Revenues Revenue
                            RevenueFromContractWithCustomerExcludingAssessedTax
                            RevenueFromContractWithCustomer]
      revenue_concepts.each do |name|
        vals = concept_values(name, limit: limit)
        return vals unless vals.empty?
      end
      nil
    end

    def get_net_income(limit: 1)
      v = concept_values("NetIncomeLoss", limit: limit)
      v.empty? ? nil : v
    end

    def get_operating_income(limit: 1)
      v = concept_values("OperatingIncomeLoss", limit: limit)
      v.empty? ? nil : v
    end

    def get_total_assets(limit: 1)
      v = concept_values("Assets", limit: limit)
      v.empty? ? nil : v
    end

    def get_total_liabilities(limit: 1)
      v = concept_values("Liabilities", limit: limit)
      v.empty? ? nil : v
    end

    def get_stockholders_equity(limit: 1)
      v = concept_values("StockholdersEquity", limit: limit)
      v.empty? ? nil : v
    end

    def get_operating_cash_flow(limit: 1)
      v = concept_values("NetCashProvidedByUsedInOperatingActivities", limit: limit)
      v.empty? ? nil : v
    end

    def get_free_cash_flow(limit: nil)
      op = concept_values("NetCashProvidedByUsedInOperatingActivities", limit: limit || 1)
      capex = concept_values("PaymentsToAcquirePropertyPlantAndEquipment", limit: limit || 1)
      return nil unless op&.any? && capex&.any?

      op_val = op.first["val"]
      capex_val = capex.first["val"]
      [{ "end" => op.first["end"], "val" => op_val + capex_val }]
    end

    def get_gross_profit(limit: 1)
      v = concept_values("GrossProfit", limit: limit)
      v.empty? ? nil : v
    end

    def get_earnings_per_share(limit: 1)
      v = concept_values("EarningsPerShareDiluted", limit: limit)
      v = concept_values("EarningsPerShareBasic", limit: limit) if v.empty?
      v.empty? ? nil : v
    end

    # Trailing Twelve Months (TTM) calculations

    def ttm(concept_name)
      values = concept_values(concept_name, limit: 5)
      return nil if values.length < 2

      sorted = values.sort_by { |v| v["end"] || v["start"] || "" }
      latest = sorted.last
      return nil unless latest

      year_ago = sorted.reverse.find do |v|
        v["end"] && latest["end"] && v["end"] < latest["end"]
      end
      return nil unless year_ago

      { "end" => latest["end"], "val" => latest["val"].to_f }
    end

    def ttm_revenue
      ttm("Revenues")
    end

    def ttm_net_income
      ttm("NetIncomeLoss")
    end

    def ttm_operating_income
      ttm("OperatingIncomeLoss")
    end

    private

    def fetch_facts
      url = Config.company_facts_url(@cik)
      Edgar.http_client.download_json(url)
    rescue StandardError => e
      { "error" => e.message }
    end

    def extract_statement(concept_names, periods)
      result = {}
      concept_names.each do |name|
        values = concept_values(name, limit: periods)
        result[name] = values if values.any?
      end
      result
    end
  end
end
