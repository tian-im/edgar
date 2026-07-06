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

    def concept_values(name, limit: nil, annual: nil)
      c = concept(name)
      return [] unless c

      units = c["units"]
      return [] unless units

      values = units.values.flatten

      if annual
        has_fp = values.first&.key?("fp")
        if has_fp
          fy_values = values.select { |v| v["fp"] == "FY" }
          values = fy_values unless fy_values.empty?
        end
      end

      values = values.sort do |a, b|
        cmp = (b["end"] || b["start"] || "") <=> (a["end"] || a["start"] || "")
        cmp = (a["start"] || "") <=> (b["start"] || "") if cmp.zero?
        cmp
      end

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
    # When +limit:+ is given, returns an array of raw fact hashes (legacy).
    # Otherwise returns a single numeric value (matching Python edgartools).

    def get_revenue(limit: nil, annual: true, period: nil)
      revenue_concepts = %w[RevenueFromContractWithCustomerExcludingAssessedTax
                            RevenueFromContractWithCustomer
                            Revenues Revenue]
      if limit
        revenue_concepts.each do |name|
          vals = concept_values(name, limit: limit, annual: annual)
          return vals unless vals.empty?
        end
      else
        revenue_concepts.each do |name|
          val = _select_value(name, annual: annual, period: period)
          return val if val
        end
      end
      nil
    end

    def get_net_income(limit: nil, annual: true, period: nil)
      if limit
        v = concept_values("NetIncomeLoss", limit: limit, annual: annual)
        v.empty? ? nil : v
      else
        _select_value("NetIncomeLoss", annual: annual, period: period)
      end
    end

    def get_operating_income(limit: nil, annual: true, period: nil)
      if limit
        v = concept_values("OperatingIncomeLoss", limit: limit, annual: annual)
        v.empty? ? nil : v
      else
        _select_value("OperatingIncomeLoss", annual: annual, period: period)
      end
    end

    def get_total_assets(limit: nil, annual: true, period: nil)
      if limit
        v = concept_values("Assets", limit: limit, annual: annual)
        v.empty? ? nil : v
      else
        _select_value("Assets", annual: annual, period: period)
      end
    end

    def get_total_liabilities(limit: nil, annual: true, period: nil)
      if limit
        v = concept_values("Liabilities", limit: limit, annual: annual)
        v.empty? ? nil : v
      else
        _select_value("Liabilities", annual: annual, period: period)
      end
    end

    def get_stockholders_equity(limit: nil, annual: true, period: nil)
      if limit
        v = concept_values("StockholdersEquity", limit: limit, annual: annual)
        v.empty? ? nil : v
      else
        _select_value("StockholdersEquity", annual: annual, period: period)
      end
    end
    alias get_shareholders_equity get_stockholders_equity

    def get_operating_cash_flow(limit: nil, annual: true, period: nil)
      if limit
        v = concept_values("NetCashProvidedByUsedInOperatingActivities", limit: limit, annual: annual)
        v.empty? ? nil : v
      else
        _select_value("NetCashProvidedByUsedInOperatingActivities", annual: annual, period: period)
      end
    end

    def get_free_cash_flow(limit: nil, annual: true)
      op = _select_value("NetCashProvidedByUsedInOperatingActivities", annual: annual)
      capex = _select_value("PaymentsToAcquirePropertyPlantAndEquipment", annual: annual)
      return nil unless op && capex

      if limit
        end_date = concept_values("NetCashProvidedByUsedInOperatingActivities", limit: 1,
                                                                                annual: annual)&.first&.dig("end")
        [{ "end" => end_date, "val" => op - capex.abs }]
      else
        op - capex.abs
      end
    end

    def get_gross_profit(limit: nil, annual: true, period: nil)
      if limit
        v = concept_values("GrossProfit", limit: limit, annual: annual)
        v.empty? ? nil : v
      else
        _select_value("GrossProfit", annual: annual, period: period)
      end
    end

    def get_earnings_per_share(limit: nil, annual: true, period: nil)
      if limit
        v = concept_values("EarningsPerShareDiluted", limit: limit, annual: annual)
        v = concept_values("EarningsPerShareBasic", limit: limit, annual: annual) if v.empty?
        v.empty? ? nil : v
      else
        val = _select_value("EarningsPerShareDiluted", annual: annual, period: period)
        val || _select_value("EarningsPerShareBasic", annual: annual, period: period)
      end
    end

    def get_current_assets(limit: nil, annual: true, period: nil)
      if limit
        v = concept_values("AssetsCurrent", limit: limit, annual: annual)
        v.empty? ? nil : v
      else
        _select_value("AssetsCurrent", annual: annual, period: period)
      end
    end

    def get_current_liabilities(limit: nil, annual: true, period: nil)
      if limit
        v = concept_values("LiabilitiesCurrent", limit: limit, annual: annual)
        v.empty? ? nil : v
      else
        _select_value("LiabilitiesCurrent", annual: annual, period: period)
      end
    end

    def get_capital_expenditures(limit: nil, annual: true, period: nil)
      if limit
        v = concept_values("PaymentsToAcquirePropertyPlantAndEquipment", limit: limit, annual: annual)
        v.empty? ? nil : v
      else
        _select_value("PaymentsToAcquirePropertyPlantAndEquipment", annual: annual, period: period)
      end
    end

    def get_shares_outstanding_basic(limit: nil, annual: true, period: nil)
      if limit
        v = concept_values("EntityCommonStockSharesOutstanding", limit: limit, annual: annual)
        v.empty? ? nil : v
      else
        _select_value("EntityCommonStockSharesOutstanding", annual: annual, period: period)
      end
    end

    # rubocop:disable Naming/AccessorMethodName
    def get_shares_outstanding_diluted(limit: nil, annual: true, period: nil)
      if limit
        v = concept_values("WeightedAverageNumberOfDilutedSharesOutstanding", limit: limit, annual: annual)
        v = concept_values("DilutedAverageShares", limit: limit, annual: annual) if v.empty?
        v.empty? ? nil : v
      else
        val = _select_value("WeightedAverageNumberOfDilutedSharesOutstanding", annual: annual, period: period)
        val || _select_value("DilutedAverageShares", annual: annual, period: period)
      end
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

        fp = nil
        fy = end_date ? Date.parse(end_date).year : nil
        if start_date && end_date
          duration = days_between(start_date, end_date)
          fp = "FY" if duration > 300
        end

        value = {
          "val" => fact[:value].to_i,
          "end" => end_date,
          "start" => start_date,
          "fp" => fp,
          "fy" => fy,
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

    # Select the best single value for a concept, matching Python edgartools'
    # _get_standardized_concept_value semantics.
    # When +annual+ is true (default), prefers FY (fiscal-year) facts.
    # When +period+ is given (e.g. "2025-FY"), filters to that specific period.
    # When two facts share the same end date, the longer-duration (earlier start) fact wins.
    def _select_value(concept_name, annual: true, period: nil)
      c = concept(concept_name)
      return nil unless c

      values = c["units"]&.values&.flatten || []
      return nil if values.empty?

      if annual && period.nil?
        has_fp = values.first&.key?("fp")
        if has_fp
          fy_values = values.select { |v| v["fp"] == "FY" }
          values = fy_values unless fy_values.empty?
        end
      end

      if period
        fy_str, fp_str = period.split("-")
        values = values.select { |v| v["fy"]&.to_s == fy_str && v["fp"] == fp_str }
      end

      return nil if values.empty?

      best = values.min do |a, b|
        cmp = (b["end"] || b["start"] || "") <=> (a["end"] || a["start"] || "")
        cmp = (a["start"] || "") <=> (b["start"] || "") if cmp.zero?
        cmp
      end

      best["val"]
    end
  end
  # rubocop:enable Metrics/ClassLength
end
