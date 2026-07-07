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

    # Trailing Twelve Months (TTM) calculations

    # rubocop:disable Metrics/AbcSize
    def ttm(concept_name)
      values = concept_values(concept_name, limit: nil, annual: false)
      return nil if values.empty?

      has_fp = values.first&.key?("fp")

      if has_fp
        quarterly = values.select { |v| %w[Q1 Q2 Q3 Q4].include?(v["fp"]) }
        annual = values.select { |v| v["fp"] == "FY" }

        if quarterly.length >= 4
          sorted_q = quarterly.sort_by { |v| v["end"] || v["start"] || "" }
          ttm_qs = sorted_q.last(4)
          sum = ttm_qs.sum { |v| v["val"].to_f }
          return { "end" => ttm_qs.last["end"], "val" => sum }
        end

        if annual.length >= 2
          sorted_a = annual.sort_by { |v| v["end"] || v["start"] || "" }
          latest = sorted_a.last
          year_ago = sorted_a.reverse.find { |v| v["end"] && latest["end"] && v["end"] < latest["end"] }
          return nil unless year_ago

          return { "end" => latest["end"], "val" => latest["val"].to_f - year_ago["val"].to_f }
        end

        return nil
      end

      sorted = values.sort_by { |v| v["end"] || v["start"] || "" }
      return nil if sorted.length < 2

      latest = sorted.last
      year_ago = sorted.reverse.find do |v|
        v["end"] && latest["end"] && v["end"] < latest["end"]
      end
      return nil unless year_ago

      { "end" => latest["end"], "val" => latest["val"].to_f - year_ago["val"].to_f }
    end
    # rubocop:enable Metrics/AbcSize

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

    # Select the best single value for a concept, matching Python edgartools'
    # _get_standardized_concept_value semantics.
    # When +annual+ is true (default), prefers FY (fiscal-year) facts.
    # When +period+ is given (e.g. "2025-FY"), filters to that specific period.
    # When two facts share the same end date, the longer-duration (earlier start) fact wins.
    # Matches Python edgartools' fallback: if annual: true yields no results
    # (e.g. balance sheet instant facts), falls back to the most recent fact.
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
        values = values.select { |v| v["fy"].to_s == fy_str && v["fp"] == fp_str }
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
