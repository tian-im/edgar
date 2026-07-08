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

      # Sort by filed date desc, then end date desc (matching Python edgartools'
      # max by (filing_date, period_end) semantics)
      values = values.sort_by { |v| [v["end"] || "", v["end"] || ""] }.reverse

      values = values.first(limit) if limit
      values
    end

    def concepts
      @facts_map.keys
    end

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
      # Matches Python edgartools EntityFacts concept variants
      revenue_concepts = %w[RevenueFromContractWithCustomerExcludingAssessedTax
                            SalesRevenueNet
                            Revenues Revenue
                            TotalRevenues NetSales]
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
      # Matches Python edgartools EntityFacts concept variants
      net_income_concepts = %w[NetIncomeLoss ProfitLoss NetIncome
                               NetEarnings NetIncomeLossAttributableToParent]
      if limit
        net_income_concepts.each do |name|
          v = concept_values(name, limit: limit, annual: annual)
          return v unless v.empty?
        end
      else
        net_income_concepts.each do |name|
          val = _select_value(name, annual: annual, period: period)
          return val if val
        end
      end
      nil
    end

    def get_operating_income(limit: nil, annual: true, period: nil)
      # Matches Python edgartools EntityFacts concept variants
      op_income_concepts = %w[OperatingIncomeLoss OperatingIncome
                              IncomeLossFromOperations OperatingProfit]
      if limit
        op_income_concepts.each do |name|
          v = concept_values(name, limit: limit, annual: annual)
          return v unless v.empty?
        end
      else
        op_income_concepts.each do |name|
          val = _select_value(name, annual: annual, period: period)
          return val if val
        end
      end
      nil
    end

    def get_total_assets(limit: nil, annual: true, period: nil)
      # Matches Python edgartools EntityFacts concept variants
      asset_concepts = %w[Assets TotalAssets AssetsCurrent]
      if limit
        asset_concepts.each do |name|
          v = concept_values(name, limit: limit, annual: annual)
          return v unless v.empty?
        end
      else
        asset_concepts.each do |name|
          val = _select_value(name, annual: annual, period: period)
          return val if val
        end
      end
      nil
    end

    def get_total_liabilities(limit: nil, annual: true, period: nil)
      # Matches Python edgartools EntityFacts concept variants
      liability_concepts = %w[Liabilities TotalLiabilities LiabilitiesAndStockholdersEquity]
      if limit
        liability_concepts.each do |name|
          v = concept_values(name, limit: limit, annual: annual)
          return v unless v.empty?
        end
      else
        liability_concepts.each do |name|
          val = _select_value(name, annual: annual, period: period)
          return val if val
        end
      end
      nil
    end

    def get_shareholders_equity(limit: nil, annual: true, period: nil)
      # Matches Python edgartools EntityFacts concept variants
      equity_concepts = %w[StockholdersEquity ShareholdersEquity
                           TotalEquity PartnersCapital MembersEquity]
      if limit
        equity_concepts.each do |name|
          v = concept_values(name, limit: limit, annual: annual)
          return v unless v.empty?
        end
      else
        equity_concepts.each do |name|
          val = _select_value(name, annual: annual, period: period)
          return val if val
        end
      end
      nil
    end
    alias get_stockholders_equity get_shareholders_equity

    def get_gross_profit(limit: nil, annual: true, period: nil)
      # Matches Python edgartools EntityFacts concept variants
      gross_profit_concepts = %w[GrossProfit GrossMargin]
      if limit
        gross_profit_concepts.each do |name|
          v = concept_values(name, limit: limit, annual: annual)
          return v unless v.empty?
        end
      else
        gross_profit_concepts.each do |name|
          val = _select_value(name, annual: annual, period: period)
          return val if val
        end
      end
      nil
    end

    # Select the best single value for a concept, matching Python edgartools'
    # _get_standardized_concept_value semantics.
    # When +annual+ is true (default), prefers FY (fiscal-year) facts.
    # When +period+ is given (e.g. "2025-FY"), filters to that specific period.
    # When multiple facts exist, selects by (end desc) matching Python's
    # max by (period_end). FilingFacts doesn't have filed dates, so falls
    # back to most recent end date.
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

      # Select by end date desc (FilingFacts lacks filed dates, so use end date)
      best = values.max_by { |v| v["end"] || v["start"] || "" }

      best["val"]
    end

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

        # Skip segmented (dimension-level) facts — prefer entity-level
        # (no segment dimensions) to avoid picking product/geographic
        # segment values over total-entity values.
        next if ctx[:segmented]

        end_date = ctx[:end_date] || ctx[:instant]
        start_date = ctx[:start_date]

        fp = nil
        fy = end_date ? Date.parse(end_date).year : nil
        if start_date && end_date
          duration = days_between(start_date, end_date)
          fp = "FY" if duration > 300
        end

        value = {
          "val" => fact[:value].to_f,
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
  end
  # rubocop:enable Metrics/ClassLength
end
