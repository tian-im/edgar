# frozen_string_literal: true

module Edgar
  # XBRL financial facts (US-GAAP, IFRS, DEI) for a CIK entity.
  # rubocop:disable Metrics/ClassLength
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

    STATEMENT_CONCEPTS = {
      "IncomeStatement" => %w[Revenues Revenue RevenueFromContractWithCustomerExcludingAssessedTax
                              RevenueFromContractWithCustomer CostOfGoodsAndServicesSold
                              GrossProfit OperatingExpenses OperatingIncomeLoss
                              NonoperatingIncomeExpensePlusInterestAndDividendIncome
                              IncomeLossFromContinuingOperationsBeforeIncomeTaxExpenseBenefit
                              IncomeTaxExpenseBenefit NetIncomeLoss
                              EarningsPerShareBasic EarningsPerShareDiluted
                              WeightedAverageNumberOfSharesOutstandingBasic
                              WeightedAverageNumberOfDilutedSharesOutstanding],
      "BalanceSheet" => %w[Assets CurrentAssets CashAndCashEquivalentsAtCarryingValue
                           AccountsReceivableNetCurrent InventoryNet
                           PropertyPlantAndEquipmentNet AssetsCurrent LiabilitiesCurrent
                           LongTermDebtCurrent LongTermDebtNoncurrent Liabilities
                           StockholdersEquity StockholdersEquityIncludingPortionAttributableToNoncontrollingInterest
                           RetainedEarningsAccumulatedDeficit
                           CommonStocksIncludingAdditionalPaidInCapital TreasuryStockValue],
      "CashFlowStatement" => %w[NetCashProvidedByUsedInOperatingActivities
                                NetCashProvidedByUsedInInvestingActivities
                                NetCashProvidedByUsedInFinancingActivities
                                CashAndCashEquivalentsPeriodIncreaseDecrease],
      "ComprehensiveIncome" => %w[ComprehensiveIncomeNetOfTax
                                  OtherComprehensiveIncomeLossNetOfTax
                                  ComprehensiveIncomeNetOfTaxAttributableToParent
                                  ComprehensiveIncomeNetOfTaxAttributableToNoncontrollingInterest],
      "StatementOfEquity" => %w[StockholdersEquity
                                StockholdersEquityIncludingPortionAttributableToNoncontrollingInterest
                                RetainedEarningsAccumulatedDeficit
                                CommonStocksIncludingAdditionalPaidInCapital TreasuryStockValue
                                AccumulatedOtherComprehensiveIncomeLossNetOfTax
                                ComprehensiveIncomeNetOfTax Dividends]
    }.freeze

    def list_concepts(search: nil, statement: nil, limit: nil)
      result = us_gaap.keys.map { |k| { name: k, label: us_gaap[k]["label"] } }

      if statement
        concepts_for_statement = STATEMENT_CONCEPTS[statement] || []
        result = result.select { |c| concepts_for_statement.include?(c[:name]) }
      end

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
      revenue_concepts = %w[RevenueFromContractWithCustomerExcludingAssessedTax
                            RevenueFromContractWithCustomer
                            Revenues Revenue]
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
      [{ "end" => op.first["end"], "val" => op_val - capex_val.abs }]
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

    def get_current_assets(limit: 1)
      v = concept_values("AssetsCurrent", limit: limit)
      v.empty? ? nil : v
    end

    def get_current_liabilities(limit: 1)
      v = concept_values("LiabilitiesCurrent", limit: limit)
      v.empty? ? nil : v
    end

    def get_capital_expenditures(limit: 1)
      v = concept_values("PaymentsToAcquirePropertyPlantAndEquipment", limit: limit)
      v.empty? ? nil : v
    end

    def get_shares_outstanding_basic(limit: 1)
      v = concept_values("EntityCommonStockSharesOutstanding", limit: limit)
      v.empty? ? nil : v
    end

    def get_shares_outstanding_diluted(limit: 1)
      v = concept_values("WeightedAverageNumberOfDilutedSharesOutstanding", limit: limit)
      v = concept_values("DilutedAverageShares", limit: limit) if v.empty?
      v.empty? ? nil : v
    end

    # rubocop:disable Naming/AccessorMethodName
    def get_currency_symbol
      us_gaap.each_value do |concept|
        units = concept["units"]
        next unless units

        units.each_key do |unit|
          return unit if unit.is_a?(String) && unit.length <= 3 && unit == unit.upcase
        end
      end
      nil
    end

    def get_financial_metrics
      {
        revenue: get_revenue&.first&.dig("val"),
        net_income: get_net_income&.first&.dig("val"),
        operating_income: get_operating_income&.first&.dig("val"),
        total_assets: get_total_assets&.first&.dig("val"),
        total_liabilities: get_total_liabilities&.first&.dig("val"),
        stockholders_equity: get_stockholders_equity&.first&.dig("val"),
        operating_cash_flow: get_operating_cash_flow&.first&.dig("val"),
        free_cash_flow: get_free_cash_flow&.first&.dig("val"),
        gross_profit: get_gross_profit&.first&.dig("val"),
        eps: get_earnings_per_share&.first&.dig("val"),
        current_assets: get_current_assets&.first&.dig("val"),
        current_liabilities: get_current_liabilities&.first&.dig("val"),
        capital_expenditures: get_capital_expenditures&.first&.dig("val")
      }
    end
    # rubocop:enable Naming/AccessorMethodName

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

      { "end" => latest["end"], "val" => latest["val"].to_f - year_ago["val"].to_f }
    end

    def ttm_revenue
      result = ttm("RevenueFromContractWithCustomerExcludingAssessedTax")
      return result if result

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
  # rubocop:enable Metrics/ClassLength
end
