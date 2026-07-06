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
                    └── XBRL::XBRL     ← XML financial data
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
| `Edgar::EntityFacts` | XBRL financial facts (US-GAAP, IFRS) |
| `Edgar::DataObjects` | Dispatch by form type (TenK, TenQ, Form4, etc.) |
| `Edgar::FilingIndex` | Parses SEC quarterly index gzip files |

## Conventions

- **Modules**: `Edgar::PascalCase`, file `lib/edgar/snake_case.rb`
- **Inflections**: `http_client` → `HTTPClient`, `xbrl` → `XBRL` (defined in `lib/edgar.rb`)
- **Error handling**: rescue broadly, `warn` message, return graceful fallback
- **HTTP**: always use `Edgar.http_client` singleton (`download_json` / `download_text`)
- **URLs**: add new endpoints as methods in `Edgar::Config`

## SEC Constraints

- Rate limit: **10 requests/second** (enforced)
- User-Agent must include `EDGAR_IDENTITY` (Name + email)
- CIK is 10-digit zero-padded in URLs

## Development

```bash
bundle install
bundle exec rspec        # tests (300 examples, 100% line coverage)
gem build ruby-edgar.gemspec  # build gem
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
4. **Only intended files** — Stage only files relevant to the change. Do not stage unrelated diffs (e.g., `opencode.json`, `Gemfile.lock` unless intentionally modified).

The pre-commit hook enforces all of these automatically, but agents should verify before attempting the commit to avoid wasted hook runs.

## Dependencies

- faraday ~> 2.0, faraday-retry ~> 2.0
- nokogiri ~> 1.15
- zeitwerk ~> 2.6
- dev: rspec ~> 3.12, vcr ~> 6.0, webmock ~> 3.18
