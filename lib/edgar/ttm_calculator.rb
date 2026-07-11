# frozen_string_literal: true

module Edgar
  # Calculates Trailing Twelve Months (TTM) values from quarterly financial facts.
  #
  # Matches Python edgartools' TTMCalculator algorithm:
  #   1. Classify facts by period duration (quarter: 70-120d, YTD_6M: 140-229d,
  #      YTD_9M: 230-329d, annual: 330-420d)
  #   2. Derive Q2=YTD_6M-Q1, Q3=YTD_9M-YTD_6M, Q4=FY-YTD_9M
  #   3. Take 4 most recent quarters and sum them.
  # Falls back to fp-based quarterly selection when values lack start dates.
  class TTMCalculator
    QUARTER_MIN_DAYS = 70
    QUARTER_MAX_DAYS = 120
    YTD_6M_MIN_DAYS = 140
    YTD_6M_MAX_DAYS = 229
    YTD_9M_MIN_DAYS = 230
    YTD_9M_MAX_DAYS = 329
    ANNUAL_MIN_DAYS = 330
    ANNUAL_MAX_DAYS = 420

    PERIODIC_FORMS = %w[10-K 10-K/A 10-Q 10-Q/A 20-F 20-F/A 40-F 40-F/A 6-K 6-K/A].freeze

    def initialize(values)
      @values = values
    end

    # Returns a hash with "end" and "val" keys, or nil if insufficient data.
    def calculate
      all_quarters = quarterize(@values)
      return nil if all_quarters.length < 4

      ttm_qs = all_quarters.last(4)
      sum = ttm_qs.sum { |v| v["val"].to_f }
      { "end" => ttm_qs.last["end"], "val" => sum }
    end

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
  end
end
