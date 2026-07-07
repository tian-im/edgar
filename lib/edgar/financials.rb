# frozen_string_literal: true

module Edgar
  # Wraps EntityFacts/FilingFacts with statement rendering and convenience
  # accessors matching Python edgartools' Financials API.
  # rubocop:disable Metrics/ClassLength
  class Financials
    attr_reader :facts

    def initialize(cik: nil, facts: nil)
      @facts = facts || EntityFacts.new(cik: cik)
    end

    def available?
      @facts.available?
    end

    def income_statement(periods: 4)
      concepts = %w[Revenues Revenue
                    RevenueFromContractWithCustomerExcludingAssessedTax
                    RevenueFromContractWithCustomer
                    CostOfGoodsAndServicesSold
                    GrossProfit OperatingExpenses
                    OperatingIncomeLoss
                    NonoperatingIncomeExpensePlusInterestAndDividendIncome
                    IncomeLossFromContinuingOperationsBeforeIncomeTaxExpenseBenefit
                    IncomeTaxExpenseBenefit
                    NetIncomeLoss
                    EarningsPerShareBasic
                    EarningsPerShareDiluted
                    WeightedAverageNumberOfSharesOutstandingBasic
                    WeightedAverageNumberOfDilutedSharesOutstanding]
      extract_concepts(concepts, periods)
    end

    def balance_sheet(periods: 4)
      concepts = %w[Assets CurrentAssets
                    CashAndCashEquivalentsAtCarryingValue
                    AccountsReceivableNetCurrent
                    InventoryNet
                    PropertyPlantAndEquipmentNet
                    AssetsCurrent LiabilitiesCurrent
                    LongTermDebtCurrent LongTermDebtNoncurrent
                    Liabilities StockholdersEquity
                    StockholdersEquityIncludingPortionAttributableToNoncontrollingInterest
                    RetainedEarningsAccumulatedDeficit
                    CommonStocksIncludingAdditionalPaidInCapital
                    TreasuryStockValue]
      extract_concepts(concepts, periods)
    end

    def cashflow_statement(periods: 4)
      concepts = %w[NetCashProvidedByUsedInOperatingActivities
                    NetCashProvidedByUsedInInvestingActivities
                    NetCashProvidedByUsedInFinancingActivities
                    CashAndCashEquivalentsPeriodIncreaseDecrease
                    CashAndCashEquivalentsAtCarryingValue]
      extract_concepts(concepts, periods)
    end

    def statement_of_equity(periods: 4)
      concepts = %w[StockholdersEquity
                    StockholdersEquityIncludingPortionAttributableToNoncontrollingInterest
                    RetainedEarningsAccumulatedDeficit
                    CommonStocksIncludingAdditionalPaidInCapital
                    TreasuryStockValue
                    AccumulatedOtherComprehensiveIncomeLossNetOfTax
                    ComprehensiveIncomeNetOfTax
                    Dividends]
      extract_concepts(concepts, periods)
    end

    def comprehensive_income(periods: 4)
      concepts = %w[ComprehensiveIncomeNetOfTax
                    OtherComprehensiveIncomeLossNetOfTax
                    ComprehensiveIncomeNetOfTaxAttributableToParent
                    ComprehensiveIncomeNetOfTaxAttributableToNoncontrollingInterest]
      extract_concepts(concepts, periods)
    end

    # Delegates to EntityFacts/FilingFacts for the 7 core EntityFacts accessors
    def get_revenue(limit: nil, annual: true, period: nil)
      @facts.get_revenue(limit: limit, annual: annual, period: period)
    end

    def get_net_income(limit: nil, annual: true, period: nil)
      @facts.get_net_income(limit: limit, annual: annual, period: period)
    end

    def get_operating_income(limit: nil, annual: true, period: nil)
      @facts.get_operating_income(limit: limit, annual: annual, period: period)
    end

    def get_total_assets(limit: nil, annual: true, period: nil)
      @facts.get_total_assets(limit: limit, annual: annual, period: period)
    end

    def get_total_liabilities(limit: nil, annual: true, period: nil)
      @facts.get_total_liabilities(limit: limit, annual: annual, period: period)
    end

    def get_shareholders_equity(limit: nil, annual: true, period: nil)
      @facts.get_shareholders_equity(limit: limit, annual: annual, period: period)
    end
    alias get_stockholders_equity get_shareholders_equity

    def get_gross_profit(limit: nil, annual: true, period: nil)
      @facts.get_gross_profit(limit: limit, annual: annual, period: period)
    end

    # Financials-specific convenience accessors matching Python edgartools
    # Financials API. These use @facts._select_value and @facts.concept_values
    # since Python Financials implements them via XBRL statement rendering
    # (not available in ruby-edgar yet).

    def get_operating_cash_flow(limit: nil, annual: true, period: nil)
      if limit
        v = @facts.concept_values("NetCashProvidedByUsedInOperatingActivities", limit: limit, annual: annual)
        v.empty? ? nil : v
      else
        @facts._select_value("NetCashProvidedByUsedInOperatingActivities", annual: annual, period: period)
      end
    end

    def get_free_cash_flow(limit: nil, annual: true)
      op = @facts._select_value("NetCashProvidedByUsedInOperatingActivities", annual: annual)
      capex = @facts._select_value("PaymentsToAcquirePropertyPlantAndEquipment", annual: annual)
      return nil unless op && capex

      if limit
        end_date = @facts.concept_values(
          "NetCashProvidedByUsedInOperatingActivities", limit: 1, annual: annual
        )&.first&.dig("end")
        [{ "end" => end_date, "val" => op - capex.abs }]
      else
        op - capex.abs
      end
    end

    def get_earnings_per_share(limit: nil, annual: true, period: nil)
      if limit
        v = @facts.concept_values("EarningsPerShareDiluted", limit: limit, annual: annual)
        v = @facts.concept_values("EarningsPerShareBasic", limit: limit, annual: annual) if v.empty?
        v.empty? ? nil : v
      else
        val = @facts._select_value("EarningsPerShareDiluted", annual: annual, period: period)
        val || @facts._select_value("EarningsPerShareBasic", annual: annual, period: period)
      end
    end

    def get_current_assets(limit: nil, annual: true, period: nil)
      if limit
        v = @facts.concept_values("AssetsCurrent", limit: limit, annual: annual)
        v.empty? ? nil : v
      else
        @facts._select_value("AssetsCurrent", annual: annual, period: period)
      end
    end

    def get_current_liabilities(limit: nil, annual: true, period: nil)
      if limit
        v = @facts.concept_values("LiabilitiesCurrent", limit: limit, annual: annual)
        v.empty? ? nil : v
      else
        @facts._select_value("LiabilitiesCurrent", annual: annual, period: period)
      end
    end

    def get_capital_expenditures(limit: nil, annual: true, period: nil)
      if limit
        v = @facts.concept_values("PaymentsToAcquirePropertyPlantAndEquipment", limit: limit, annual: annual)
        v.empty? ? nil : v
      else
        @facts._select_value("PaymentsToAcquirePropertyPlantAndEquipment", annual: annual, period: period)
      end
    end

    def get_shares_outstanding_basic(limit: nil, annual: true, period: nil)
      if limit
        v = @facts.concept_values("EntityCommonStockSharesOutstanding", limit: limit, annual: annual)
        v.empty? ? nil : v
      else
        @facts._select_value("EntityCommonStockSharesOutstanding", annual: annual, period: period)
      end
    end

    def get_shares_outstanding_diluted(limit: nil, annual: true, period: nil)
      if limit
        v = @facts.concept_values("WeightedAverageNumberOfDilutedSharesOutstanding", limit: limit, annual: annual)
        v = @facts.concept_values("DilutedAverageShares", limit: limit, annual: annual) if v.empty?
        v.empty? ? nil : v
      else
        val = @facts._select_value("WeightedAverageNumberOfDilutedSharesOutstanding", annual: annual, period: period)
        val || @facts._select_value("DilutedAverageShares", annual: annual, period: period)
      end
    end

    # rubocop:disable Naming/AccessorMethodName
    def get_currency_symbol
      @facts.us_gaap.each_value do |concept|
        units = concept["units"]
        next unless units

        units.each_key do |unit|
          return unit if unit.is_a?(String) && unit.length <= 3 && unit == unit.upcase
        end
      end
      # For FilingFacts, try the facts_map
      if @facts.respond_to?(:facts_map)
        @facts.facts_map.each_value do |values|
          next unless values.any?

          values.each do |v|
            return v["unit"] if v["unit"].is_a?(String) && v["unit"].length <= 3 && v["unit"] == v["unit"].upcase
          end
        end
      end
      "USD"
    end

    def get_financial_metrics
      {
        revenue: get_revenue,
        net_income: get_net_income,
        operating_income: get_operating_income,
        total_assets: get_total_assets,
        total_liabilities: get_total_liabilities,
        stockholders_equity: get_stockholders_equity,
        operating_cash_flow: get_operating_cash_flow,
        free_cash_flow: get_free_cash_flow,
        gross_profit: get_gross_profit,
        eps: get_earnings_per_share,
        current_assets: get_current_assets,
        current_liabilities: get_current_liabilities,
        capital_expenditures: get_capital_expenditures
      }
    end
    # rubocop:enable Naming/AccessorMethodName

    class << self
      def extract(filing)
        xbrl = filing.xbrl
        facts = if xbrl
                  FilingFacts.new(xbrl, form_type: filing.form)
                else
                  EntityFacts.new(cik: filing.cik)
                end
        new(facts: facts)
      rescue StandardError => e
        warn "Failed to extract financials from filing: #{e.message}"
        nil
      end
    end

    private

    def extract_concepts(concept_names, periods)
      result = {}
      concept_names.each do |name|
        values = @facts.concept_values(name, limit: periods)
        result[name] = { label: concept_label(name), values: values } if values.any?
      end
      result
    end

    def concept_label(concept_name)
      concept = @facts.concept(concept_name)
      concept ? concept["label"] : concept_name
    end
  end
  # rubocop:enable Metrics/ClassLength
end
