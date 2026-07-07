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

    # Trailing Twelve Months (TTM) calculations.
    # Matches Python edgartools' TTMCalculator:
    #   1. Classify facts by period duration (quarter: 70-120d, YTD_6M: 140-229d,
    #      YTD_9M: 230-329d, annual: 330-420d)
    #   2. Derive Q2=YTD_6M-Q1, Q3=YTD_9M-YTD_6M, Q4=FY-YTD_9M
    #   3. Take 4 most recent quarters and sum them.
    # Falls back to fp-based quarterly selection when values lack start dates.

    def ttm(concept_name)
      values = concept_values(concept_name, limit: nil, annual: false)
      return nil if values.empty?

      all_quarters = quarterize(values)
      return nil if all_quarters.length < 4

      ttm_qs = all_quarters.last(4)
      sum = ttm_qs.sum { |v| v["val"].to_f }
      { "end" => ttm_qs.last["end"], "val" => sum }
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

    # Duration constants matching Python's DurationBucket
    QUARTER_MIN_DAYS = 70
    QUARTER_MAX_DAYS = 120
    YTD_6M_MIN_DAYS = 140
    YTD_6M_MAX_DAYS = 229
    YTD_9M_MIN_DAYS = 230
    YTD_9M_MAX_DAYS = 329
    ANNUAL_MIN_DAYS = 330
    ANNUAL_MAX_DAYS = 420

    PERIODIC_FORMS = %w[10-K 10-K/A 10-Q 10-Q/A 20-F 20-F/A 40-F 40-F/A 6-K 6-K/A].freeze

    private

    def quarterize(values)
      quarters, ytd_6m, ytd_9m, annual_facts = classify_by_duration(values)

      return fp_based_quarters(values) if all_empty?(quarters, ytd_6m, ytd_9m, annual_facts)

      quarters = dedup_by_end(quarters)
      ytd_6m = dedup_by_end(ytd_6m)
      ytd_9m = dedup_by_end(ytd_9m)
      annual_facts = dedup_by_end(annual_facts)

      derived = []
      derived.concat(derive_q2(quarters, ytd_6m))
      derived.concat(derive_q3(ytd_6m, ytd_9m))
      derived.concat(derive_q4(quarters, ytd_9m, annual_facts))

      all_quarters = quarters + derived
      all_quarters = dedup_by_end(all_quarters)
      all_quarters.sort_by { |v| v["end"] || v["start"] || "" }
    end

    def all_empty?(*arrays)
      arrays.all?(&:empty?)
    end

    def classify_by_duration(values)
      quarters = []
      ytd_6m = []
      ytd_9m = []
      annual_facts = []

      values.each do |v|
        days = duration_days(v["start"], v["end"])
        next unless days

        if days.between?(QUARTER_MIN_DAYS, QUARTER_MAX_DAYS)
          quarters << v
        elsif days.between?(YTD_6M_MIN_DAYS, YTD_6M_MAX_DAYS)
          ytd_6m << v
        elsif days.between?(YTD_9M_MIN_DAYS, YTD_9M_MAX_DAYS)
          ytd_9m << v
        elsif days.between?(ANNUAL_MIN_DAYS, ANNUAL_MAX_DAYS)
          annual_facts << v
        end
      end

      [quarters, ytd_6m, ytd_9m, annual_facts]
    end

    def fp_based_quarters(values)
      has_fp = values.first&.key?("fp")
      return [] unless has_fp

      quarterly = values.select { |v| %w[Q1 Q2 Q3 Q4].include?(v["fp"]) }
      quarterly.sort_by { |v| v["end"] || v["start"] || "" }
    end

    def duration_days(start_str, end_str)
      return nil unless start_str && end_str

      (Date.parse(end_str) - Date.parse(start_str)).to_i
    rescue ArgumentError
      nil
    end

    def dedup_by_end(values)
      return [] if values.empty?

      by_end = {}
      values.each do |v|
        key = v["end"]
        next unless key

        existing = by_end[key]
        by_end[key] = v if existing.nil? || (filing_priority(v) <=> filing_priority(existing)).positive?
      end
      by_end.values.sort_by { |v| v["end"] || "" }
    end

    def filing_priority(value)
      form = value["form"] || ""
      tier = PERIODIC_FORMS.include?(form) ? 1 : 0
      [tier, value["filed"] || ""]
    end

    def derive_q2(quarters, ytd_6m)
      derived = []
      ytd_6m.each do |ytd6|
        q1 = find_prior_by_end(quarters, before: ytd6["end"])
        next unless q1

        q2_val = ytd6["val"].to_f - q1["val"].to_f
        next if q2_val.negative?

        derived << { "val" => q2_val, "end" => ytd6["end"], "fp" => "Q2" }
      end
      derived
    end

    def derive_q3(ytd_6m, ytd_9m)
      derived = []
      ytd_9m.each do |ytd9|
        ytd6 = find_prior_by_end(ytd_6m, before: ytd9["end"])
        next unless ytd6

        q3_val = ytd9["val"].to_f - ytd6["val"].to_f
        next if q3_val.negative?

        derived << { "val" => q3_val, "end" => ytd9["end"], "fp" => "Q3" }
      end
      derived
    end

    def derive_q4(quarters, ytd_9m, annual_facts)
      derived = []
      annual_facts.each do |fy|
        ytd9 = find_prior_by_end(ytd_9m, before: fy["end"])
        unless ytd9
          # Fallback: Q4 = FY - (Q1+Q2+Q3) from discrete quarters
          fy_quarters = quarters.select do |q|
            q["end"] && fy["end"] && q["end"] < fy["end"] &&
              fy["start"] && q["start"] && q["start"] >= fy["start"]
          end
          fy_quarters = dedup_by_end(fy_quarters)
          next if fy_quarters.length < 3

          q1q2q3 = fy_quarters.last(3)
          q4_val = fy["val"].to_f - q1q2q3.sum { |q| q["val"].to_f }
          next if q4_val.negative?

          derived << { "val" => q4_val, "end" => fy["end"], "fp" => "Q4" }
          next
        end

        q4_val = fy["val"].to_f - ytd9["val"].to_f
        next if q4_val.negative?

        derived << { "val" => q4_val, "end" => fy["end"], "fp" => "Q4" }
      end
      derived
    end

    def find_prior_by_end(values, before:)
      candidates = values.select { |v| v["end"] && before && v["end"] < before }
      candidates.max_by { |v| v["end"] || "" }
    end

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
