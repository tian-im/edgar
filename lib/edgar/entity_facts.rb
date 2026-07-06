# frozen_string_literal: true

module Edgar
  # XBRL financial facts (US-GAAP, IFRS, DEI) for a CIK entity.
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

    def list_concepts(search: nil, _statement: nil, limit: nil)
      result = us_gaap.keys.map { |k| { name: k, label: us_gaap[k]["label"] } }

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
end
