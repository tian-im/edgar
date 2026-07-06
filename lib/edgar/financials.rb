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

    def get_stockholders_equity(limit: nil, annual: true, period: nil)
      @facts.get_stockholders_equity(limit: limit, annual: annual, period: period)
    end
    alias get_shareholders_equity get_stockholders_equity

    def get_operating_cash_flow(limit: nil, annual: true, period: nil)
      @facts.get_operating_cash_flow(limit: limit, annual: annual, period: period)
    end

    def get_free_cash_flow(limit: nil, annual: true)
      @facts.get_free_cash_flow(limit: limit, annual: annual)
    end

    def get_gross_profit(limit: nil, annual: true, period: nil)
      @facts.get_gross_profit(limit: limit, annual: annual, period: period)
    end

    def get_earnings_per_share(limit: nil, annual: true, period: nil)
      @facts.get_earnings_per_share(limit: limit, annual: annual, period: period)
    end

    def get_current_assets(limit: nil, annual: true, period: nil)
      @facts.get_current_assets(limit: limit, annual: annual, period: period)
    end

    def get_current_liabilities(limit: nil, annual: true, period: nil)
      @facts.get_current_liabilities(limit: limit, annual: annual, period: period)
    end

    def get_capital_expenditures(limit: nil, annual: true, period: nil)
      @facts.get_capital_expenditures(limit: limit, annual: annual, period: period)
    end

    def get_shares_outstanding_basic(limit: nil, annual: true, period: nil)
      @facts.get_shares_outstanding_basic(limit: limit, annual: annual, period: period)
    end

    def get_shares_outstanding_diluted(limit: nil, annual: true, period: nil)
      @facts.get_shares_outstanding_diluted(limit: limit, annual: annual, period: period)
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
