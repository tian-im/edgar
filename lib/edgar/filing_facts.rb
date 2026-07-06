# frozen_string_literal: true

module Edgar
  # Financial facts extracted from a filing's XBRL instance document,
  # providing the same duck-typed interface as EntityFacts but scoped
  # to the periods relevant to the filing (annual for 10-K, quarterly for 10-Q).
  # rubocop:disable Metrics/ClassLength
  class FilingFacts
    attr_reader :form_type, :contexts, :facts_map

    def initialize(xbrl, form_type: nil)
      @xbrl = xbrl
      @form_type = form_type
      @contexts = build_context_index
      @facts_map = build_facts_map
    end

    def available?
      @facts_map.any?
    end

    def concept(name)
      values = @facts_map[name]
      return nil unless values&.any?

      { "label" => name, "units" => { "USD" => values } }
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

    def concepts
      @facts_map.keys
    end

    def list_concepts(search: nil, statement: nil, limit: nil)
      result = @facts_map.keys.map { |k| { name: k, label: k } }

      if statement
        concepts_for = STATEMENT_CONCEPTS[statement] || []
        result = result.select { |c| concepts_for.include?(c[:name]) }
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

    def us_gaap
      @facts_map
    end

    def ifrs_full
      {}
    end

    def dei
      {}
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

    # rubocop:disable Naming/AccessorMethodName
    def get_shares_outstanding_diluted(limit: 1)
      v = concept_values("WeightedAverageNumberOfDilutedSharesOutstanding", limit: limit)
      v = concept_values("DilutedAverageShares", limit: limit) if v.empty?
      v.empty? ? nil : v
    end

    def get_currency_symbol
      @facts_map.each_value do |values|
        next unless values.any?

        values.each do |v|
          return v["unit"] if v["unit"].is_a?(String) && v["unit"].length <= 3 && v["unit"] == v["unit"].upcase
        end
      end
      "USD"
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

    private

    def build_context_index
      @xbrl.context_refs.to_h { |ctx| [ctx[:id], ctx] }
    end

    def build_facts_map
      map = {}
      @xbrl.financial_concepts.each do |fact|
        name = fact[:name]
        ctx = @contexts[fact[:context_ref]]
        next unless ctx

        next unless period_matches_form?(ctx)

        end_date = ctx[:end_date] || ctx[:instant]
        start_date = ctx[:start_date]

        value = {
          "val" => fact[:value].to_i,
          "end" => end_date,
          "start" => start_date,
          "unit" => extract_unit(fact[:unit_ref])
        }

        map[name] ||= []
        map[name] << value
      end
      map
    end

    def period_matches_form?(context)
      return true unless @form_type

      if @form_type.start_with?("10-K")
        if context[:start_date] && context[:end_date]
          duration = days_between(context[:start_date], context[:end_date])
          return false if duration < 300 && duration.positive?
        end
      elsif @form_type.start_with?("10-Q")
        if context[:start_date] && context[:end_date]
          duration = days_between(context[:start_date], context[:end_date])
          return false if duration > 200
        end
      end
      true
    end

    def days_between(start_str, end_str)
      (Date.parse(end_str) - Date.parse(start_str)).to_i
    rescue ArgumentError
      0
    end

    def extract_unit(unit_ref)
      return nil unless unit_ref

      unit = @xbrl.units.find { |u| u[:id] == unit_ref }
      return nil unless unit

      measure = unit[:measure]
      measure&.sub("iso4217:", "")
    end
  end
  # rubocop:enable Metrics/ClassLength
end
