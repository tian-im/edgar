# frozen_string_literal: true

module Edgar
  # Wraps EntityFacts with XBRL statement rendering, standardized concept
  # lookups, and label fallback patterns matching Python edgartools.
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

    def get_revenue(limit: 1)
      @facts.get_revenue(limit: limit)
    end

    def get_net_income(limit: 1)
      @facts.get_net_income(limit: limit)
    end

    def get_operating_income(limit: 1)
      @facts.get_operating_income(limit: limit)
    end

    def get_total_assets(limit: 1)
      @facts.get_total_assets(limit: limit)
    end

    def get_total_liabilities(limit: 1)
      @facts.get_total_liabilities(limit: limit)
    end

    def get_stockholders_equity(limit: 1)
      @facts.get_stockholders_equity(limit: limit)
    end

    def get_operating_cash_flow(limit: 1)
      @facts.get_operating_cash_flow(limit: limit)
    end

    def get_free_cash_flow(limit: nil)
      @facts.get_free_cash_flow(limit: limit)
    end

    def get_gross_profit(limit: 1)
      @facts.get_gross_profit(limit: limit)
    end

    def get_earnings_per_share(limit: 1)
      @facts.get_earnings_per_share(limit: limit)
    end

    def get_current_assets(limit: 1)
      @facts.get_current_assets(limit: limit)
    end

    def get_current_liabilities(limit: 1)
      @facts.get_current_liabilities(limit: limit)
    end

    def get_capital_expenditures(limit: 1)
      @facts.get_capital_expenditures(limit: limit)
    end

    def get_shares_outstanding_basic(limit: 1)
      @facts.get_shares_outstanding_basic(limit: limit)
    end

    def get_shares_outstanding_diluted(limit: 1)
      @facts.get_shares_outstanding_diluted(limit: limit)
    end

    # rubocop:disable Naming/AccessorMethodName
    def get_currency_symbol
      @facts.get_currency_symbol
    end

    def get_financial_metrics
      @facts.get_financial_metrics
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
end
