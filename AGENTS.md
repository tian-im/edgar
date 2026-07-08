# Edgar — Agent Guide

## Project Overview

A Ruby library for accessing SEC EDGAR filings. Port of the Python [edgartools](https://github.com/dgunning/edgartools) library.

```
Bundle:  ruby-edgar 0.1.0
Ruby:    >= 3.0
License: MIT
```

## Architecture

```
Edgar.Company("AAPL")
  └── Company < Entity
        ├── EntityData      ← data.sec.gov/submissions/CIK*.json
        ├── EntityFacts     ← data.sec.gov/api/xbrl/companyfacts/CIK*.json
        └── Filings         ← sec.gov/Archives/edgar/full-index/*.gz
              └── Filing
                    ├── FilingHeader   ← <SEC-HEADER> parsing
                    ├── FilingHomepage ← HTML table of attachments
                    ├── Attachments    ← collection of Attachment
                    ├── XBRL::XBRL     ← XML financial data
                    └── FilingFacts    ← XBRL instance scoped by form type
                          └── Financials  ← wraps EntityFacts or FilingFacts
```

### Key Components

| Class | Responsibility |
|---|---|
| `Edgar::Config` | SEC endpoint URLs, rate limit constants |
| `Edgar::HTTPClient` | Faraday wrapper, rate limiting, gzip handling |
| `Edgar::Entity` | Base class wrapping SEC submissions API |
| `Edgar::Company < Entity` | Ticker → CIK resolution |
| `Edgar::Filing` | Single filing: form, date, text, attachments, XBRL |
| `Edgar::Filings` | Enumerable collection with filter/latest/summary |
| `Edgar::EntityFacts` | XBRL financial facts from SEC facts API (US-GAAP, IFRS). Provides `get_revenue`, `get_net_income`, `get_operating_income`, `get_total_assets`, `get_total_liabilities`, `get_shareholders_equity`, `get_gross_profit`. All accept `annual:`/`period:` params; `limit:` returns `Array[Hash]` |
| `Edgar::FilingFacts` | Same duck-type as EntityFacts but extracted from a filing's XBRL instance; scoped to annual (10-K) or quarterly (10-Q) periods |
| `Edgar::Financials` | Wraps EntityFacts or FilingFacts with statement rendering. Has ALL convenience accessors (incl. `get_operating_cash_flow`, `get_free_cash_flow`, `get_earnings_per_share`, `get_current_assets`, `get_current_liabilities`, `get_capital_expenditures`, `get_shares_outstanding_basic/diluted`, `get_currency_symbol`, `get_financial_metrics`) — matching Python edgartools' Financials API |
| `Edgar::DataObjects` | Dispatch by form type (TenK, TenQ, Form4, etc.) |
| `Edgar::FilingIndex` | Parses SEC quarterly index gzip files |

## Conventions

- **Modules**: `Edgar::PascalCase`, file `lib/edgar/snake_case.rb`
- **Inflections**: `http_client` → `HTTPClient`, `xbrl` → `XBRL` (defined in `lib/edgar.rb`)
- **Error handling**: rescue broadly, `warn` message, return graceful fallback
- **HTTP**: always use `Edgar.http_client` singleton (`download_json` / `download_text`)
- **URLs**: add new endpoints as methods in `Edgar::Config`
- **Fact accessors**: `EntityFacts#get_*` / `FilingFacts#get_*` return `Numeric` by default, accept `annual:` (default `true`) and `period:` (e.g. `"2025-FY"`). Pass `limit: N` to get `Array[Hash]` of raw facts. Prefer `select_value` (aliased as `_select_value`, now public) over `concept_values` for new lookups to maintain consistent period-selection logic.
- **Value selection**: `select_value` picks the best fact using `max_by { [filed, end] }` — matching Python's `max by (filing_date, period_end)`. This prefers most recently filed, then most recent period end.
- **Concept chains**: Matches Python edgartools' `_get_standardized_concept_value` fallback chains (6 variants for revenue, 5 for net income, etc.)
- **TTM**: `EntityFacts#ttm` matches Python edgartools' `TTMCalculator`. Classifies facts by period duration (quarter: 70-120d, YTD_6M: 140-229d, YTD_9M: 230-329d, annual: 330-420d). Derives Q2=YTD_6M-Q1, Q3=YTD_9M-YTD_6M, Q4=FY-YTD_9M. Deduplicates by period_end (preferring periodic forms and most recent filing_date). Sums 4 most recent quarters. Returns `nil` when fewer than 4 quarters available (no incorrect annual-difference fallback). Falls back to `fp`-based quarterly selection when values lack `start` dates.
- **Financials**: `Company#financials` tries XBRL from the latest 10-K/20-F/40-F first (matching Python), falling back to `EntityFacts` if no filing or XBRL available.
- **Financials accessors**: Methods that exist in Python Financials but not Python EntityFacts (`get_operating_cash_flow`, `get_free_cash_flow`, `get_current_assets`, `get_current_liabilities`, `get_capital_expenditures`, `get_shares_outstanding_basic/diluted`, `get_currency_symbol`, `get_financial_metrics`, `get_earnings_per_share`) are implemented in Ruby's `Financials` using `@facts.concept_values` and `@facts._select_value`, since Ruby lacks XBRL statement rendering.
- **XBRL values**: `FilingFacts#build_facts_map` uses `to_f` (not `to_i`) to preserve decimal facts like EPS.
- **XBRL `financial_concepts`**: Searches all namespaces containing `us-gaap` or `dei`, not just the first one discovered.
- **`us_gaap` structural difference**: `EntityFacts#us_gaap` returns `Hash<String, Hash>` (concept → `{"units" => {"USD" => [...]}}`). `FilingFacts#us_gaap` returns `Hash<String, Array>` (concept → `[{"val" => ..., "unit" => "USD"}]`). Code that iterates `us_gaap` values must handle both formats — check `is_a?(Array)` for FilingFacts (use `v["unit"]` per-fact) vs expecting `concept["units"]` for EntityFacts. `Financials#get_currency_symbol` was fixed to handle this; it no longer crashes when `@facts` is a `FilingFacts`.

## SEC Constraints

- Rate limit: **10 requests/second** (enforced)
- User-Agent must include `EDGAR_IDENTITY` (Name + email)
- CIK is 10-digit zero-padded in URLs

## Development

```bash
bundle install
bundle exec rspec                          # all tests (763 examples, 100% coverage)
bundle exec parallel_test spec/ -n 2 --type rspec  # parallel (~49s)
gem build ruby-edgar.gemspec                # build gem
```

## Pre-commit Hook

The repo uses `.githooks/pre-commit` to run RuboCop autofix + full test suite with coverage check on every commit. Install:

```bash
git config core.hooksPath .githooks
```

## Commit Requirements

Before committing, the agent **must** ensure:

1. **RuboCop clean** — Run `bundle exec rubocop lib/` and fix all offenses. If a rule cannot be fixed, use an inline `# rubocop:disable RuleName` with a comment explaining why.
2. **Tests pass** — Run `bundle exec rspec` and fix all failures. Never commit with failing tests.
3. **Coverage maintained** — The hook enforces 100% line coverage. Do not reduce coverage.
4. **Zero VCR errors** — Check for unstubbed HTTP requests: `bundle exec rspec 2>&1 | grep -c "VCR does not know how to handle"` should output 0. Fix VCR errors by adding WebMock stubs, re-recording cassettes, or adding `ignore_request` rules in `spec_helper.rb`.
5. **Only intended files** — Stage only files relevant to the change. Do not stage unrelated diffs (e.g., `opencode.json`, `Gemfile.lock` unless intentionally modified).

The pre-commit hook enforces all of these automatically, but agents should verify before attempting the commit to avoid wasted hook runs.

After making important changes to the codebase (new classes, changed APIs, updated conventions), agents **must** review and update `AGENTS.md` to keep it in sync.

## Dependencies

- faraday ~> 2.0, faraday-retry ~> 2.0
- nokogiri ~> 1.15
- zeitwerk ~> 2.6
- dev: rspec ~> 3.12, vcr ~> 6.0, webmock ~> 3.18
