# edgartools: Python vs Ruby — API Comparison

## Overview

| Dimension             | Python (`edgartools`)                                    | Ruby (`ruby-edgar`)                |
| --------------------- | -------------------------------------------------------- | ---------------------------------- |
| **Version**           | ~5.x (mature, 1000+ tests)                               | 0.1.0 (early stage, 300+ tests)    |
| **Codebase size**     | ~60+ source files, ~250KB+                               | ~15 source files, ~5KB             |
| **Dependencies**      | httpx, pandas, pyarrow, rich                             | faraday, nokogiri, zeitwerk        |
| **Form data objects** | 40+ form types with structured parsing                   | 7 form types in `DataObjects`      |
| **XBRL parsing**      | Deep: concept graphs, standardization, TTM, dimensional   | Basic: raw fact extraction         |
| **Financials**        | Standardized accessors + multi-period + TTM              | Basic concept-based extraction     |
| **Search**            | Full-text grep, company name search                      | None                               |
| **AI integration**    | MCP server, Claude skills, LLM context                   | None                               |
| **Storage/caching**   | Local + cloud (DataMule)                                 | None                               |

---

## Module-Level API

| Operation                | Python                                    | Ruby                                      | Status              |
| ------------------------ | ----------------------------------------- | ----------------------------------------- | ------------------- |
| Set identity             | `set_identity("name@email.com")`            | `ENV["EDGAR_IDENTITY"]`                     | Ruby uses env only  |
| Company by ticker        | `Company("AAPL")`                           | `Edgar.Company("AAPL")`                     | Equivalent          |
| Company by CIK           | `Entity(320193)`                            | `Edgar.get_entity(320193)`                  | Equivalent          |
| Load filings             | `get_filings(2024, 1)`                      | `Edgar.get_filings(2024, 1)`                | Equivalent          |
| Current filings          | `get_filings()`                             | —                                         | **Missing in Ruby** |
| Load by accession        | `get_by_accession_number("...")`            | —                                         | **Missing in Ruby** |
| Filing search            | `find(identifier)`                          | —                                         | **Missing in Ruby** |
| Pagination               | `.next()` / `.previous()`                     | —                                         | **Missing in Ruby** |
| Full-text search         | `search_filings("query")`                    | —                                         | **Missing in Ruby** |
| Filed To pandas          | `filings.to_pandas()`                       | `filings.to_hashes`                        | Ruby returns hashes |

---

## Company / Entity

| Feature                  | Python                                      | Ruby                                           | Status              |
| ------------------------ | ------------------------------------------- | ---------------------------------------------- | ------------------- |
| CIK, name                | `cik` / `name`                                | `cik` / `display_name`                           | Equivalent          |
| Tickers                  | `tickers`                                    | `tickers` / `primary_ticker`                      | Equivalent          |
| Exchanges                | `exchanges`                                  | `exchanges`                                     | Equivalent          |
| SIC / industry           | `sic` / `industry`                             | `sic` / `industry`                                | Equivalent          |
| Fiscal year end          | `fiscal_year_end`                            | `fiscal_year_end`                               | Equivalent          |
| Latest 10-K/10-Q         | `latest_tenk` / `latest_tenq`                  | `latest_tenk` / `latest_tenq`                     | Equivalent          |
| Get filings              | `get_filings(form="10-K")`                   | `get_filings(form: "10-K")`                     | Equivalent          |
| Financial facts          | `get_facts()` / `get_financials()`              | `facts` / `financials`                            | Equivalent          |
| Income statement         | `income_statement(period="annual")`          | `facts.income_statement(periods: 4)`             | Ruby: basic         |
| Balance sheet            | `balance_sheet(period="quarterly")`          | `facts.balance_sheet(periods: 4)`                | Ruby: basic         |
| Cash flow statement      | `cashflow_statement(period="ttm")`           | `facts.cashflow_statement(periods: 4)`           | Ruby: basic         |
| Standardized revenue     | `get_revenue()`                              | —                                              | **Missing in Ruby** |
| Standardized net income  | `get_net_income()`                           | —                                              | **Missing in Ruby** |
| TTM calculations         | `get_ttm("Revenues")`                        | —                                              | **Missing in Ruby** |
| Shares outstanding       | `shares_outstanding`                         | —                                              | **Missing in Ruby** |
| Public float             | `public_float`                               | —                                              | **Missing in Ruby** |
| Filer category           | `filer_type`, `is_foreign`, `is_fund`         | —                                              | **Missing in Ruby** |
| Name search              | `find_company("Apple")`                      | —                                              | **Missing in Ruby** |
| List concepts            | `list_concepts(search="revenue")`            | `facts.list_concepts(search: "revenue")`         | Equivalent          |

---

## Filing

| Feature              | Python                 | Ruby | Status             |
| -------------------- | ---------------------- | ---- | ------------------ |
| Form, date, CIK      | ✅                     | ✅   | Equivalent         |
| SGML text            | `full_text_submission` | `sgml` | Equivalent       |
| Header parsing       | `filing.header`          | `filing.header` | Equivalent     |
| Homepage parsing     | `filing.homepage`        | `filing.homepage` | Equivalent   |
| Attachments          | `filing.attachments`     | `filing.attachments` | Equivalent |
| XBRL facts           | `filing.xbrl()`          | `filing.xbrl`        | Equivalent     |
| HTML/XML content     | ✅                     | ✅   | Equivalent         |
| Section markers      | `sections()`           | `section_markers` / `sections` | Both limited for iXBRL |
| Typed data object    | `filing.obj()`           | `DataObjects.for(filing)` | Equivalent    |
| Text search          | `filing.search("query")` | —  | **Missing in Ruby**|
| Markdown output      | `filing.markdown()`      | —  | **Missing in Ruby**|
| Open in browser      | `filing.open()`          | —  | **Missing in Ruby**|

---

## EntityFacts / XBRL

| Feature                 | Python | Ruby | Status                |
| ----------------------- | ------ | ---- | --------------------- |
| Fact lookup             | ✅     | ✅   | Equivalent            |
| Concept listing         | ✅     | ✅   | Equivalent            |
| US-GAAP / IFRS / DEI    | ✅     | ✅   | Equivalent            |
| Concept values (sorted) | ✅     | ✅   | Equivalent            |
| Financial statements    | ✅     | ✅   | Ruby: hardcoded concepts |
| IFRS support            | ✅     | ✅   | Equivalent            |
| Standardized concepts   | ✅     | —  | **Missing in Ruby**       |
| Concept graph/hierarchy | ✅     | —  | **Missing in Ruby**       |
| TTM calculations        | ✅     | —  | **Missing in Ruby**       |
| Dimensional analysis    | ✅     | —  | **Missing in Ruby**       |
| Notes to financials     | ✅     | —  | **Missing in Ruby**       |
| Rendering engine        | ✅     | —  | **Missing in Ruby**       |
| Multi-filing analyze    | ✅     | —  | **Missing in Ruby**       |

---

## Filings Collection

| Feature          | Python              | Ruby | Status      |
| ---------------- | ------------------- | ---- | ----------- |
| Enumerable       | ✅                  | ✅   | Equivalent  |
| Filter by form   | `.filter(form=)`      | `.filter(form:)` | Equivalent |
| Filter by CIK    | `.filter(cik=)`       | `.filter(cik:)`  | Equivalent |
| Filter by date   | `.filter(date=":")` | `.filter(filing_date:)` | Ruby: exact date only |
| Amendments flag  | `.filter(amendments=)` | —  | **Missing in Ruby** |
| Multi-form filter| `.filter(form=["10-K","10-Q"])` | — | **Missing in Ruby** |
| Head / Tail      | ✅                  | ✅   | Equivalent  |
| Latest           | ✅                  | ✅   | Equivalent  |
| Sample           | ✅                  | ✅   | Equivalent  |
| Group by form    | ✅                  | ✅   | Equivalent  |
| Summary          | —                  | `summary` | Ruby only   |
| Pagination       | `.next()` / `.previous()` | — | **Missing in Ruby** |

---

## Data Objects (Form-Specific Typed Parsing)

**Present in both (7 types):** 10-K, 10-Q, 8-K, Form 4, Schedule 13D, Schedule 13G, 13F-HR, NPORT-P

**Python only (30+ types):**

| Category              | Forms                                                                   |
| --------------------- | ----------------------------------------------------------------------- |
| **Insider ownership** | Form 3, Form 5 (full XML parse)                                         |
| **Funds**             | N-CSR/N-CSRS, N-CEN, N-MFP2/N-MFP3, N-PX, 24F-2NT, 497K                |
| **Offerings**         | Form D, Form C/C-U/C-AR/C-TR, S-1, S-3, 424B1-8, F-1, F-3, DRS         |
| **Proxy**             | DEF 14A, DEFA14A, DEFM14A, DEFC14A, PRE 14A, all proxy variants         |
| **Foreign**           | 20-F, 40-F, 6-K                                                         |
| **Correspondence**    | CORRESP, UPLOAD                                                         |
| **Other**             | 144, EFFECT, MA-I, MA, ATS-N, X-17A-5, TA-1/TA-2/TA-W, CFPORTAL, SBSE  |
| **ABS**               | 10-D with CMBS data                                                     |

---

## AAPL Verification — Key Values

The integration tests verify these real SEC values for Apple Inc. (AAPL):

| Field                | Expected Value                        |
| -------------------- | ------------------------------------- |
| CIK                  | 320193                                |
| Display Name         | "Apple Inc."                          |
| Tickers              | ["AAPL"]                              |
| Exchanges            | ["NASDAQ"] (varies)                   |
| SIC                  | "3571" (String from SEC API)          |
| Entity Type          | "operating"                           |
| State of Incorp.     | "CA"                                  |
| Filing (latest 10-K) | `0000320193-25-000079` (FY2025 filing) |
| Header Form Type     | "10-K" (`CONFORMED SUBMISSION TYPE`)  |
| Filer CIK (header)   | "0000320193" (zero-padded to 10 digits)|

> Note: The SEC submissions API returns SIC as a string (+`"3571"`) not an integer. The filing
> text uses modern iXBRL format, so traditional "Item 1. Business" section markers are not
> present in the raw SGML text. Section extraction works best for older plain-text filings.
>
> Period of report for the latest 10-K is `"20250927"` (Apple's FY2025 ended Sep 27, 2025).

---

## Key Gaps Summary

### Critical (core functionality):
1. **Standardized financial metrics** — `get_revenue()`, `get_net_income()`, TTM
2. **Company name search** — `find_company("Apple")`
3. **Multi-form/date range filtering** — `filter(form=["10-K","10-Q"], date=":")`
4. **Full-text search** — inside filings (`filing.search("going concern")`)
5. **Pagination** — `.next()` / `.previous()` for large filing sets

### Major (form coverage):
6. **Fund analysis** — 13F, N-PORT, N-CSR, N-MFP, N-PX, 497K parsers
7. **Proxy statements** — Executive compensation, DEF 14A
8. **Full insider trading** — Form 3, 5, Form 4 XML ownership parsing
9. **Offerings** — Form D, C, S-1, S-3, 424B prospectus
10. **Foreign filers** — 20-F, 40-F, 6-K

### XBRL gaps:
11. **Concept graph** — Parent-child hierarchy for drill-down
12. **Dimensional data** — Segment/breakdown analysis
13. **Rendering engine** — Table display matching SEC viewer
14. **Standardization** — Company labels → canonical concepts

### Infrastructure gaps:
15. **Storage/caching** — Local SQLite + cloud sync
16. **AI integration** — MCP server, Claude skill, LLM `to_context()`
17. **Browser/terminal** — `filing.open()`, `filing.view()`
18. **Markdown conversion** — `filing.markdown()` for RAG pipelines
