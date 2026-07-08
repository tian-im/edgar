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
      concepts = %w[WeightedAverageNumberOfSharesOutstandingBasic
                    EntityCommonStockSharesOutstanding
                    CommonStockSharesOutstanding]
      if limit
        concepts.each do |name|
          v = @facts.concept_values(name, limit: limit, annual: annual)
          return v unless v.empty?
        end
      else
        concepts.each do |name|
          val = @facts._select_value(name, annual: annual, period: period)
          return val if val
        end
      end
      nil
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

    # rubocop:disable Naming/AccessorMethodName, Metrics/MethodLength
    def get_currency_symbol
      # Map ISO 4217 currency codes to symbols (matches Python edgartools)
      currency_symbols = {
        "USD" => "$",
        "EUR" => "\u20AC",
        "GBP" => "\u00A3",
        "JPY" => "\u00A5",
        "CAD" => "C$",
        "CHF" => "Fr",
        "AUD" => "A$",
        "CNY" => "\u00A5",
        "HKD" => "HK$",
        "NZD" => "NZ$",
        "SEK" => "kr",
        "NOK" => "kr",
        "DKK" => "kr",
        "INR" => "\u20B9",
        "BRL" => "R$",
        "ZAR" => "R",
        "MXN" => "Mex$",
        "SGD" => "S$",
        "TWD" => "NT$",
        "KRW" => "\u20A9",
        "RUB" => "\u20BD",
        "PLN" => "z\u0142",
        "TRY" => "\u20BA",
        "ILS" => "\u20AA"
      }.freeze

      # Try to find the currency from us-gaap units.
      # EntityFacts returns Hash-format concepts with a "units" sub-hash.
      # FilingFacts returns Array-format concepts with a "unit" string key.
      @facts.us_gaap.each_value do |concept|
        if concept.is_a?(Array)
          # FilingFacts format: each element is a fact hash with "unit" key
          concept.each do |v|
            unit = v["unit"]
            next unless unit.is_a?(String)

            sym = currency_symbols[unit]
            return sym if sym
            return unit if unit.length <= 3 && unit == unit.upcase
          end
        else
          # EntityFacts format: concept hash with "units" sub-hash
          units = concept["units"]
          next unless units

          units.each_key do |unit|
            sym = currency_symbols[unit]
            return sym if sym
            return unit if unit.is_a?(String) && unit.length <= 3 && unit == unit.upcase
          end
        end
      end

      # Fallback: try facts_map when us_gaap is empty (e.g. custom facts objects)
      if @facts.respond_to?(:facts_map)
        @facts.facts_map.each_value do |values|
          next unless values.any?

          values.each do |v|
            unit = v["unit"]
            next unless unit.is_a?(String)

            sym = currency_symbols[unit]
            return sym if sym
            return unit if unit.length <= 3 && unit == unit.upcase
          end
        end
      end

      # Default fallback (Python edgartools defaults to "$")
      "$"
    end

    def get_financial_metrics
      revenue = get_revenue
      net_income = get_net_income
      operating_income = get_operating_income
      total_assets = get_total_assets
      total_liabilities = get_total_liabilities
      equity = get_stockholders_equity
      ocf = get_operating_cash_flow
      fcf = get_free_cash_flow
      gross_profit = get_gross_profit
      eps = get_earnings_per_share
      current_assets = get_current_assets
      current_liabilities = get_current_liabilities
      capex = get_capital_expenditures
      shares_basic = get_shares_outstanding_basic
      shares_diluted = get_shares_outstanding_diluted

      metrics = {
        revenue: revenue,
        operating_income: operating_income,
        net_income: net_income,
        total_assets: total_assets,
        total_liabilities: total_liabilities,
        stockholders_equity: equity,
        current_assets: current_assets,
        current_liabilities: current_liabilities,
        operating_cash_flow: ocf,
        capital_expenditures: capex,
        free_cash_flow: fcf,
        shares_outstanding_basic: shares_basic,
        shares_outstanding_diluted: shares_diluted,
        gross_profit: gross_profit,
        eps: eps
      }

      # Calculate ratios (matching Python edgartools)
      if current_assets && current_liabilities&.positive?
        metrics[:current_ratio] = current_assets / current_liabilities.to_f
      end

      metrics[:debt_to_assets] = total_liabilities / total_assets.to_f if total_liabilities && total_assets&.positive?

      metrics
    end
    # rubocop:enable Naming/AccessorMethodName, Metrics/MethodLength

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
