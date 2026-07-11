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
Edgar.company("AAPL")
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
| `Edgar::Financials` | Wraps EntityFacts or FilingFacts with statement rendering. Has ALL convenience accessors (incl. `get_operating_cash_flow`, `get_free_cash_flow`, `get_earnings_per_share`, `get_current_assets`, `get_current_liabilities`, `get_capital_expenditures`, `get_shares_outstanding_basic/diluted`, `currency_symbol`, `financial_metrics`) — matching Python edgartools' Financials API |
| `Edgar::DataObjects` | Dispatch by form type (TenK, TenQ, Form4, etc.) |
| `Edgar::FilingIndex` | Parses SEC quarterly index gzip files |

## Conventions

- **Modules**: `Edgar::PascalCase`, file `lib/edgar/snake_case.rb`
- **Inflections**: `http_client` → `HTTPClient`, `xbrl` → `XBRL`, `ttm_calculator` → `TTMCalculator` (defined in `lib/edgar.rb`)
- **Error handling**: rescue broadly, `warn` message, return graceful fallback
- **HTTP**: always use `Edgar.http_client` singleton (`download_json` / `download_text`)
- **URLs**: add new endpoints as methods in `Edgar::Config`
- **Fact accessors**: `EntityFacts#get_*` / `FilingFacts#get_*` return `Numeric` by default, accept `annual:` (default `true`) and `period:` (e.g. `"2025-FY"`). Pass `limit: N` to get `Array[Hash]` of raw facts. Prefer `select_value` (aliased as `_select_value`, now public) over `concept_values` for new lookups to maintain consistent period-selection logic.
- **Value selection**: `select_value` picks the best fact using `max_by { [filed, end] }` — matching Python's `max by (filing_date, period_end)`. This prefers most recently filed, then most recent period end.
- **Concept chains**: Matches Python edgartools' `_get_standardized_concept_value` fallback chains (6 variants for revenue, 5 for net income, etc.)
- **TTM**: `EntityFacts#ttm` matches Python edgartools' `TTMCalculator`. Classifies facts by period duration (quarter: 70-120d, YTD_6M: 140-229d, YTD_9M: 230-329d, annual: 330-420d). Derives Q2=YTD_6M-Q1, Q3=YTD_9M-YTD_6M, Q4=FY-YTD_9M. Deduplicates by period_end (preferring periodic forms and most recent filing_date). Sums 4 most recent quarters. Returns `nil` when fewer than 4 quarters available (no incorrect annual-difference fallback). Falls back to `fp`-based quarterly selection when values lack `start` dates.
- **Financials**: `Company#financials` tries XBRL from the latest 10-K/20-F/40-F first (matching Python), falling back to `EntityFacts` if no filing or XBRL available.
- **Financials accessors**: Methods that exist in Python Financials but not Python EntityFacts (`get_operating_cash_flow`, `get_free_cash_flow`, `get_current_assets`, `get_current_liabilities`, `get_capital_expenditures`, `get_shares_outstanding_basic/diluted`, `currency_symbol`, `financial_metrics`, `get_earnings_per_share`) are implemented in Ruby's `Financials` using `@facts.concept_values` and `@facts._select_value`, since Ruby lacks XBRL statement rendering.
- **XBRL values**: `FilingFacts#build_facts_map` uses `to_f` (not `to_i`) to preserve decimal facts like EPS.
- **XBRL `financial_concepts`**: Searches all namespaces containing `us-gaap` or `dei`, not just the first one discovered.
- **`us_gaap` structural difference**: `EntityFacts#us_gaap` returns `Hash<String, Hash>` (concept → `{"units" => {"USD" => [...]}}`). `FilingFacts#us_gaap` returns `Hash<String, Array>` (concept → `[{"val" => ..., "unit" => "USD"}]`). Code that iterates `us_gaap` values must handle both formats — check `is_a?(Array)` for FilingFacts (use `v["unit"]` per-fact) vs expecting `concept["units"]` for EntityFacts. `Financials#currency_symbol` was fixed to handle this; it no longer crashes when `@facts` is a `FilingFacts`.
- **Form filtering with amendments**: `Filings#filter(form:)` by default includes amendment (`/A`) variants, matching Python edgartools. Pass `amendments: false` for strict exact-match only. E.g. `filter(form: "10-K")` returns both `10-K` and `10-K/A` filings; `filter(form: "10-K", amendments: false)` returns only `10-K`.

### Python Alignment Policy

This library is a **Ruby port** of Python `edgartools`. "Aligning with Python" is nuanced — some things must match exactly, others must be intentionally different. Below is the decision framework.

#### 1. VALUES — Must Match (when Python is correct)

Financial data values from `get_revenue`, `get_net_income`, `get_total_assets`, etc. **must match** Python's output **when Python's values are correct**.

**Exception**: If Python returns an incorrect or missing value due to a bug, Ruby should return the **correct** value, not copy the bug.

| Real Example | Python Result | Ruby Should Return | Action |
|---|---|---|---|
| AAPL `get_operating_cash_flow` | `null` (label matching failed) | `111,482,000,000` | **Fix Python's gap** — don't copy `null` |
| AAPL `get_revenue` | `416,161,000,000` | `416,161,000,000` | **Match exactly** |

**Verification**: Run a side-by-side comparison (like `AAPL` across both libraries). When values differ, investigate whether Python has a bug before deciding.

#### 2. BEHAVIOR — Should Match (when Python's approach is correct)

Algorithmic behavior must match Python's when Python's approach is sound:

- TTM quarter classification (duration buckets: 70-120d, 140-229d, 230-329d, 330-420d)
- Concept fallback chains (6 variants for revenue, 5 for net income, etc.)
- Form filtering with amendments (include `/A` by default)
- Value selection logic (`max by filing_date then period_end`)
- Deduplication by period_end (preferring periodic forms)

**Exception**: If Python's algorithm is buggy, Ruby should implement the **intended correct behavior**.

#### 3. NAMING — Follows Ruby Conventions (MUST NOT match Python)

This is the most common source of confusion. **Method names must follow Ruby conventions, never Python's naming.**

| ❌ Python-style (do not use) | ✅ Ruby-style (use this) | Reason |
|---|---|---|
| `Edgar.Company("AAPL")` | `Edgar.company("AAPL")` | snake_case, not PascalCase |
| `set_identity(...)` | `identity = ...` | `set_` prefix is not Ruby |
| `get_ticker()` | `ticker` / `primary_ticker` | `get_` prefix is not Ruby |
| `get_financials()` | `financials` / `annual_financials` | `get_` prefix is not Ruby |
| `is_fund()` | `fund?` | predicates end with `?` |
| `is_foreign()` | `foreign?` | predicates end with `?` |
| `get_currency_symbol()` | `currency_symbol` | `get_` prefix is not Ruby |
| `get_financial_metrics()` | `financial_metrics` | `get_` prefix is not Ruby |

**Absolute rule**: Never create PascalCase method aliases (like `alias Company company`). Never prefix readers with `get_` or writers with `set_`. Never use `is_` prefix for predicates. RuboCop's `Naming/` cops enforce these — if a disable is needed, the method name is wrong.

#### 4. ARCHITECTURE — Idiomatic Ruby (MUST NOT match Python)

- Follow Ruby/Zeitwerk conventions (one class per file, snake_case filenames)
- Use Ruby's keyword arguments, not positional args with defaults
- Use `Enumerable`, blocks, and duck typing where natural
- Don't copy Python's package layout or import patterns

#### Quick Reference: What to Compare

| Check | How to Verify |
|---|---|
| Same financial value? | Run `get_revenue` on both, assert exact match |
| Same TTM result? | Run `ttm_revenue` on both, compare value and period count |
| Same filing metadata? | Compare filing dates, accession numbers, form types |
| Same filtering behavior? | Test `filter(form:, amendments:)` edge cases |
| Ruby-style method name? | Check RuboCop doesn't flag it (`Naming/` cops) |
| Ruby-style API? | Callers use `Edgar.company("AAPL")`, not `Edgar.Company(` |

**When in doubt, ask the user.** Some decisions involve trade-offs (e.g., should we add a Ruby convenience method that Python doesn't have? Should we differ from Python's API shape for Ruby ergonomics?). Flag these for discussion.

## SEC Constraints

- Rate limit: **10 requests/second** (enforced)
- User-Agent must include `EDGAR_IDENTITY` (Name + email)
- CIK is 10-digit zero-padded in URLs

## Development

```bash
bundle install
bundle exec rspec                          # all tests (799 examples, 100% coverage)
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
