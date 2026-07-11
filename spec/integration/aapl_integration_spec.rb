# frozen_string_literal: true

KNOWN_CIK = 320_193
KNOWN_TICKER = "AAPL"
KNOWN_NAME = "Apple Inc."

RSpec.describe "Apple Inc. (AAPL) — Full API Integration" do
  # ---------------------------------------------------------------
  # Company & Entity — uses CIK directly (no tickers API needed)
  # ---------------------------------------------------------------
  context "Company and Entity lookup" do
    subject(:company) { Edgar::Company.new(cik: KNOWN_CIK) }

    describe "Company.new(cik:)" do
      it "creates a Company with the correct CIK" do
        expect(company).to be_a(Edgar::Company)
        expect(company.cik).to eq(KNOWN_CIK)
      end

      it "has no ticker when constructed by CIK" do
        expect(company.ticker).to be_nil
      end
    end

    describe "Edgar.company lookup by ticker", vcr: { cassette_name: "aapl/ticker_lookup" } do
      it "resolves AAPL to the correct Company" do
        c = Edgar.company("AAPL")
        expect(c).to be_a(Edgar::Company)
        expect(c.cik).to eq(KNOWN_CIK)
        expect(c.ticker).to eq("AAPL")
      end

      it "supports lookup by CIK integer" do
        c = Edgar.company(KNOWN_CIK)
        expect(c).to be_a(Edgar::Company)
        expect(c.cik).to eq(KNOWN_CIK)
      end

      it "supports lookup by CIK string" do
        c = Edgar.company("320193")
        expect(c).to be_a(Edgar::Company)
        expect(c.cik).to eq(KNOWN_CIK)
      end

      it "looks up CIK from ticker" do
        cik = Edgar::Company.lookup_cik("AAPL")
        expect(cik).to eq(KNOWN_CIK)
      end
    end

    describe "Company metadata (via EntityData)", vcr: { cassette_name: "aapl/submissions" } do
      it "has the correct name" do
        expect(company.display_name).to eq(KNOWN_NAME)
      end

      it "returns tickers" do
        expect(company.tickers).to be_an(Array)
        expect(company.tickers).to include("AAPL")
      end

      it "returns primary_ticker" do
        expect(company.primary_ticker).to eq("AAPL")
      end

      it "returns exchanges" do
        expect(company.exchanges).to eq(["Nasdaq"])
      end

      it "returns SIC code matching edgartools" do
        expect(company.sic).to eq("3571")
      end

      it "returns industry description matching edgartools" do
        expect(company.industry).to eq("Electronic Computers")
      end

      it "returns fiscal_year_end matching edgartools" do
        expect(company.fiscal_year_end).to eq("0926")
      end

      it "is a company (not individual)" do
        expect(company.company?).to be true
        expect(company.individual?).to be false
      end
    end

    describe "Company addresses", vcr: { cassette_name: "aapl/submissions" } do
      it "has a mailing address matching edgartools" do
        addr = company.mailing_address
        expect(addr).to be_a(Edgar::Address)
        expect(addr.street1).to eq("ONE APPLE PARK WAY")
        expect(addr.city).to eq("CUPERTINO")
        expect(addr.state_or_country).to eq("CA")
        expect(addr.zipcode).to eq("95014")
      end

      it "has a business address matching edgartools" do
        addr = company.business_address
        expect(addr).to be_a(Edgar::Address)
        expect(addr.street1).to eq("ONE APPLE PARK WAY")
        expect(addr.city).to eq("CUPERTINO")
        expect(addr.state_or_country).to eq("CA")
        expect(addr.zipcode).to eq("95014")
      end

      it "formats address to_s" do
        expect(company.mailing_address.to_s).to be_a(String)
        expect(company.mailing_address.to_s).to include("CA")
      end
    end

    describe "EntityData fields", vcr: { cassette_name: "aapl/submissions" } do
      subject(:data) { company.data }

      it "returns raw data hash" do
        expect(data.raw).to be_a(Hash)
        expect(data.to_h).to eq(data.raw)
      end

      it "returns sic_description matching edgartools" do
        expect(data.sic_description).to eq("Electronic Computers")
      end

      it "returns EIN" do
        expect(data.ein).to be_a(String)
      end

      it "returns entity type matching edgartools" do
        expect(data.entity_type).to eq("operating")
      end

      it "returns phone matching edgartools" do
        expect(data.phone).to eq("(408) 996-1010")
      end

      it "returns website" do
        expect(data.website).to be_a(String)
      end

      it "returns category" do
        expect(data.category).to be_a(String)
      end

      it "returns state of incorporation matching edgartools" do
        expect(data.state_of_incorporation).to eq("CA")
      end

      it "has recent filings" do
        expect(data.recent_filings).to be_a(Hash)
        expect(data.filing_count).to be > 0
      end

      it "is not a BDC" do
        expect(data.bdc?).to be false
      end
    end

    describe "Entity#get_filings with index", vcr: { cassette_name: "aapl/index_sample" } do
      it "returns filings filtered by form from a quarterly index" do
        filings = Edgar::Filings.from_quarter(2025, 1)
        aapl_filings = filings.filter(cik: KNOWN_CIK).filter(form: "10-K")
        expect(aapl_filings).to be_a(Edgar::Filings)
      end
    end
  end

  # ---------------------------------------------------------------
  # EntityFacts
  # ---------------------------------------------------------------
  context "EntityFacts (XBRL financial data)", vcr: { cassette_name: "aapl/facts" } do
    subject(:facts) { Edgar::EntityFacts.new(cik: KNOWN_CIK) }

    describe "availability" do
      it "is available" do
        expect(facts.available?).to be true
      end

      it "has us-gaap data" do
        expect(facts.us_gaap).to be_a(Hash)
        expect(facts.us_gaap).not_to be_empty
      end

      it "has dei data" do
        expect(facts.dei).to be_a(Hash)
        expect(facts.dei).not_to be_empty
      end

      it "has concepts list" do
        expect(facts.concepts).to be_an(Array)
        expect(facts.concepts.length).to be > 0
      end
    end

    describe "#concept" do
      it "looks up a known us-gaap concept" do
        c = facts.concept("Revenues")
        expect(c).to be_a(Hash)
        expect(c["label"]).to be_a(String)
      end

      it "looks up a dei concept" do
        c = facts.concept("EntityCommonStockSharesOutstanding")
        expect(c).to be_a(Hash)
      end

      it "returns nil for unknown concept" do
        expect(facts.concept("NoSuchConcept")).to be_nil
      end
    end

    describe "#concept_values" do
      it "returns sorted values for a known concept" do
        values = facts.concept_values("Revenues", limit: 3)
        expect(values).to be_an(Array)
        expect(values.length).to be <= 3
        if values.any?
          expect(values.first).to have_key("end")
          expect(values.first).to have_key("val")
        end
      end

      it "returns values sorted most recent first" do
        values = facts.concept_values("Revenues", limit: 5)
        if values.length >= 2
          end_dates = values.map { |v| v["end"] }.compact
          expect(end_dates).to eq(end_dates.sort.reverse)
        end
      end
    end

    describe "financial statements" do
      it "generates income statement" do
        stmt = facts.income_statement(periods: 2)
        expect(stmt).to be_a(Hash)
        expect(stmt).to have_key("Revenues")
        expect(stmt).to have_key("NetIncomeLoss")
      end

      it "generates balance sheet" do
        stmt = facts.balance_sheet(periods: 2)
        expect(stmt).to be_a(Hash)
        expect(stmt).to have_key("Assets")
        expect(stmt).to have_key("StockholdersEquity")
      end

      it "generates cashflow statement" do
        stmt = facts.cashflow_statement(periods: 2)
        expect(stmt).to be_a(Hash)
        expect(stmt).to have_key("NetCashProvidedByUsedInOperatingActivities")
      end
    end

    describe "standardized financial accessors" do
      it "get_revenue matches edgartools annual value" do
        expect(facts.get_revenue).to eq(416_161_000_000)
      end

      it "get_net_income matches edgartools annual value" do
        expect(facts.get_net_income).to eq(112_010_000_000)
      end

      it "get_total_assets matches edgartools annual value" do
        expect(facts.get_total_assets).to eq(359_241_000_000)
      end

      it "get_total_liabilities matches edgartools annual value" do
        expect(facts.get_total_liabilities).to eq(285_508_000_000)
      end

      it "get_stockholders_equity matches edgartools annual value" do
        expect(facts.get_stockholders_equity).to eq(73_733_000_000)
      end

      it "get_operating_income matches edgartools annual value" do
        expect(facts.get_operating_income).to eq(133_050_000_000)
      end

      it "get_gross_profit matches edgartools annual value" do
        expect(facts.get_gross_profit).to eq(195_201_000_000)
      end

      it "get_revenue(annual: false) matches edgartools most recent" do
        expect(facts.get_revenue(annual: false)).to eq(254_940_000_000)
      end

      it "get_net_income(annual: false) matches edgartools most recent" do
        expect(facts.get_net_income(annual: false)).to eq(71_675_000_000)
      end

      it "get_operating_income(annual: false) matches edgartools" do
        expect(facts.get_operating_income(annual: false)).to eq(86_737_000_000)
      end

      it "get_total_assets(annual: false) matches edgartools" do
        expect(facts.get_total_assets(annual: false)).to eq(371_082_000_000)
      end

      it "get_total_liabilities(annual: false) matches edgartools" do
        expect(facts.get_total_liabilities(annual: false)).to eq(264_591_000_000)
      end

      it "get_shareholders_equity(annual: false) matches edgartools" do
        expect(facts.get_shareholders_equity(annual: false)).to eq(106_491_000_000)
      end

      it "get_gross_profit(annual: false) matches edgartools" do
        expect(facts.get_gross_profit(annual: false)).to eq(124_012_000_000)
      end

      it "get_revenue(period: '2024-FY') matches edgartools" do
        expect(facts.get_revenue(period: "2024-FY")).to eq(391_035_000_000)
      end

      it "get_stockholders_equity (alias) matches" do
        expect(facts.get_stockholders_equity).to eq(facts.get_shareholders_equity)
      end

      it "get_revenue with limit: returns array of hashes" do
        vals = facts.get_revenue(limit: 3)
        expect(vals).to be_an(Array)
        expect(vals.length).to eq(3)
        expect(vals.first).to have_key("val")
        expect(vals.first).to have_key("end")
      end

      it "get_net_income with limit: returns array of hashes" do
        vals = facts.get_net_income(limit: 3)
        expect(vals).to be_an(Array)
        expect(vals.length).to eq(3)
      end

      it "financial_metrics on Company#financials returns hash with all expected keys" do
        comp = Edgar::Company.new(cik: 320_193)
        fin = comp.financials
        metrics = fin.financial_metrics
        expect(metrics).to be_a(Hash)
        # Verify all keys matching edgartools financial_metrics
        expect(metrics[:revenue]).to eq(416_161_000_000)
        expect(metrics[:net_income]).to eq(112_010_000_000)
        expect(metrics[:operating_income]).to eq(133_050_000_000)
        expect(metrics[:total_assets]).to eq(359_241_000_000)
        expect(metrics[:total_liabilities]).to eq(285_508_000_000)
        expect(metrics[:stockholders_equity]).to eq(73_733_000_000)
        expect(metrics[:current_assets]).to eq(147_957_000_000)
        expect(metrics[:current_liabilities]).to eq(165_631_000_000)
        expect(metrics[:capital_expenditures]).to eq(12_715_000_000)
        # Ruby additionally provides these (EntityFacts-based, more reliable than XBRL matching)
        expect(metrics[:operating_cash_flow]).to be_a(Numeric)
        expect(metrics[:free_cash_flow]).to be_a(Numeric)
        # Share counts matching edgartools WeightedAverageNumberOfSharesOutstandingBasic
        expect(metrics[:shares_outstanding_basic]).to eq(14_948_500_000)
        expect(metrics[:shares_outstanding_diluted]).to eq(15_004_697_000)
        # Ratio calculations matching edgartools
        expect(metrics[:current_ratio]).to be_within(0.01).of(0.893)
        expect(metrics[:debt_to_assets]).to be_within(0.01).of(0.795)
      end
    end

    describe "TTM calculations" do
      it "ttm_revenue returns hash with val and end" do
        result = facts.ttm_revenue
        expect(result).to be_a(Hash)
        expect(result).to have_key("val")
        expect(result).to have_key("end")
        expect(result["val"]).to be_a(Numeric)
        expect(result["val"]).to be > 100_000_000_000
      end

      it "ttm_net_income returns hash with val and end" do
        result = facts.ttm_net_income
        expect(result).to be_a(Hash)
        expect(result).to have_key("val")
        expect(result).to have_key("end")
        expect(result["val"]).to be_a(Numeric)
        expect(result["val"]).to be > 10_000_000_000
      end

      it "ttm_operating_income returns hash with val and end" do
        result = facts.ttm_operating_income
        expect(result).to be_a(Hash)
        expect(result).to have_key("val")
        expect(result).to have_key("end")
      end

      it "ttm returns nil for non-existent concept" do
        result = facts.ttm("NonExistentConceptNameXYZ")
        expect(result).to be_nil
      end
    end

    describe "IFRS" do
      it "ifrs_full returns empty for US filer" do
        expect(facts.ifrs_full).to eq({})
      end
    end

    describe "Company delegation" do
      it "Company#facts returns EntityFacts" do
        c = Edgar::Company.new(cik: KNOWN_CIK)
        expect(c.facts).to be_a(Edgar::EntityFacts)
        expect(c.facts.available?).to be true
      end

      it "Company#financials returns Financials" do
        c = Edgar::Company.new(cik: KNOWN_CIK)
        fin = c.financials
        expect(fin).to be_a(Edgar::Financials)
        expect(fin.available?).to be true
      end

      it "Company#financials delegates get_revenue with edgartools value" do
        expect(Edgar::Company.new(cik: KNOWN_CIK).financials.get_revenue)
          .to eq(416_161_000_000)
      end

      it "Company#financials delegates get_net_income with edgartools value" do
        expect(Edgar::Company.new(cik: KNOWN_CIK).financials.get_net_income)
          .to eq(112_010_000_000)
      end

      it "Company#financials currency_symbol matches edgartools" do
        expect(Edgar::Company.new(cik: KNOWN_CIK).financials.currency_symbol)
          .to eq("$")
      end

      it "Company#financials get_shares_outstanding_basic matches edgartools WeightedAverageNumberOfSharesOutstandingBasic" do
        expect(Edgar::Company.new(cik: KNOWN_CIK).financials.get_shares_outstanding_basic)
          .to eq(14_948_500_000)
      end

      it "Company#financials get_shares_outstanding_diluted matches edgartools" do
        expect(Edgar::Company.new(cik: KNOWN_CIK).financials.get_shares_outstanding_diluted)
          .to eq(15_004_697_000)
      end

      it "Company#financials get_operating_cash_flow returns positive value" do
        expect(Edgar::Company.new(cik: KNOWN_CIK).financials.get_operating_cash_flow)
          .to be_a(Numeric).and be > 50_000_000_000
      end

      it "Company#financials get_free_cash_flow returns positive value" do
        expect(Edgar::Company.new(cik: KNOWN_CIK).financials.get_free_cash_flow)
          .to be_a(Numeric).and be > 50_000_000_000
      end

      it "Company#financials get_total_assets matches edgartools" do
        expect(Edgar::Company.new(cik: KNOWN_CIK).financials.get_total_assets)
          .to eq(359_241_000_000)
      end

      it "Company#financials get_total_liabilities matches edgartools" do
        expect(Edgar::Company.new(cik: KNOWN_CIK).financials.get_total_liabilities)
          .to eq(285_508_000_000)
      end

      it "Company#financials get_stockholders_equity matches edgartools" do
        expect(Edgar::Company.new(cik: KNOWN_CIK).financials.get_stockholders_equity)
          .to eq(73_733_000_000)
      end

      it "Company#financials get_current_assets matches edgartools" do
        expect(Edgar::Company.new(cik: KNOWN_CIK).financials.get_current_assets)
          .to eq(147_957_000_000)
      end

      it "Company#financials get_current_liabilities matches edgartools" do
        expect(Edgar::Company.new(cik: KNOWN_CIK).financials.get_current_liabilities)
          .to eq(165_631_000_000)
      end

      it "Company#financials get_capital_expenditures matches edgartools" do
        expect(Edgar::Company.new(cik: KNOWN_CIK).financials.get_capital_expenditures)
          .to eq(12_715_000_000)
      end
    end
  end

  # ---------------------------------------------------------------
  # Company convenience methods (uses submissions + facts VCR)
  # ---------------------------------------------------------------
  context "Company convenience methods", vcr: { cassette_name: "aapl/company_convenience" } do
    subject(:company) { Edgar::Company.new(cik: KNOWN_CIK) }

    describe "Company#latest_tenk" do
      it "returns the most recent 10-K with correct metadata" do
        tenk = company.latest_tenk
        expect(tenk).to be_a(Edgar::Filing)
        expect(tenk.form).to eq("10-K")
        expect(tenk.filing_date.to_s).to eq("2025-10-31")
        expect(tenk.accession_number).to eq("0000320193-25-000079")
      end
    end

    describe "Company#latest_tenq" do
      it "returns the most recent 10-Q with correct metadata" do
        tenq = company.latest_tenq
        expect(tenq).to be_a(Edgar::Filing)
        expect(tenq.form).to eq("10-Q")
        expect(tenq.filing_date.to_s).to eq("2026-05-01")
        expect(tenq.accession_number).to eq("0000320193-26-000013")
      end
    end

    describe "Company#business_category" do
      it "returns Operating Company for Apple" do
        expect(company.business_category).to eq("Operating Company")
      end
    end

    describe "Company#operating_company?" do
      it "returns true" do
        expect(company.operating_company?).to be true
      end
    end

    describe "Company#fund?" do
      it "returns false" do
        expect(company.fund?).to be false
      end
    end

    describe "Company#financial_institution?" do
      it "returns false for Apple" do
        expect(company.financial_institution?).to be false
      end
    end

    describe "Company#foreign?" do
      it "returns false for US company" do
        expect(company.foreign?).to be false
      end
    end

    describe "Company#filer_type" do
      it "returns Domestic matching edgartools" do
        expect(company.filer_type).to eq("Domestic")
      end
    end

    describe "Company#to_s" do
      it "formats as string" do
        expect(company.to_s).to be_a(String)
        expect(company.to_s).to include("320193")
        expect(company.to_s).to include("Company")
      end
    end
  end

  # ---------------------------------------------------------------
  # Quarterly financials (10-Q XBRL)
  # ---------------------------------------------------------------
  context "Company#quarterly_financials (10-Q XBRL)", vcr: { cassette_name: "aapl/tenq_xbrl" } do
    subject(:company) { Edgar::Company.new(cik: KNOWN_CIK) }

    describe "quarterly_financials" do
      it "returns Financials wrapping FilingFacts (not EntityFacts fallback)" do
        fin = company.quarterly_financials
        expect(fin).to be_a(Edgar::Financials)
        expect(fin.available?).to be true
        expect(fin.facts).to be_a(Edgar::FilingFacts)
      end

      it "returns quarterly revenue matching edgartools (not annual fallback)" do
        fin = company.quarterly_financials
        expect(fin.get_revenue).to eq(111_184_000_000)
      end

      it "returns quarterly net income matching edgartools" do
        fin = company.quarterly_financials
        expect(fin.get_net_income).to eq(29_578_000_000)
      end

      it "returns quarterly total assets matching edgartools" do
        fin = company.quarterly_financials
        expect(fin.get_total_assets).to eq(371_082_000_000)
      end

      it "returns quarterly operating income matching edgartools" do
        fin = company.quarterly_financials
        expect(fin.get_operating_income).to eq(35_885_000_000)
      end

      it "returns quarterly total liabilities matching edgartools" do
        fin = company.quarterly_financials
        expect(fin.get_total_liabilities).to eq(264_591_000_000)
      end

      it "returns quarterly shareholders equity matching edgartools" do
        fin = company.quarterly_financials
        expect(fin.get_shareholders_equity).to eq(106_491_000_000)
      end
    end
  end

  # ---------------------------------------------------------------
  # Filing — specific AAPL 10-K
  # ---------------------------------------------------------------
  context "Filing — specific 10-K via Entity#get_filings", vcr: { cassette_name: "aapl/filing_lookup" } do
    let(:company) { Edgar::Company.new(cik: KNOWN_CIK) }

    # Find the most recent 10-K by iterating submissions data
    let(:tenk_filings) do
      Edgar::Filings.new([])
      recent = company.data.recent_filings
      forms = recent["form"] || []
      dates = recent["filingDate"] || []
      accs = recent["accessionNumber"] || []
      entries = forms.each_with_index.filter_map do |f, i|
        next unless f == "10-K"

        {
          cik: KNOWN_CIK,
          company: KNOWN_NAME,
          form: f,
          filing_date: dates[i],
          accession_number: accs[i]
        }
      end
      Edgar::Filings.new(entries)
    end

    let(:tenk) { tenk_filings.latest }

    before do
      skip "No 10-K filing found in recent filings" unless tenk
    end

    describe "Filing metadata" do
      it "returns a Filing" do
        expect(tenk).to be_a(Edgar::Filing)
      end

      it "has the correct form, CIK, company" do
        expect(tenk.form).to eq("10-K")
        expect(tenk.cik).to eq(KNOWN_CIK)
        expect(tenk.company).to eq(KNOWN_NAME)
      end

      it "has filing date and accession" do
        expect(tenk.filing_date).to be_a(Date)
        expect(tenk.accession_number).to be_a(String)
      end

      it "generates correct URLs" do
        expect(tenk.homepage_url).to include("sec.gov")
        expect(tenk.homepage_url).to include(tenk.accession_number)
        expect(tenk.text_url).to include("sec.gov")
        expect(tenk.text_url).to include(tenk.accession_number.delete("-"))
        expect(tenk.base_dir).to include("sec.gov")
      end

      it "is single-entity" do
        expect(tenk.all_ciks).to eq([KNOWN_CIK])
        expect(tenk.multi_entity?).to be false
      end
    end

    describe "Filing#header (SGML)", vcr: { cassette_name: "aapl/filing_text" } do
      subject(:header) { tenk.header }

      it "parses SEC-HEADER" do
        expect(header).to be_a(Edgar::FilingHeader)
        expect(header.fields).to be_a(Hash)
        expect(header.fields.keys.length).to be > 0
      end

      it "extracts form_type" do
        expect(header.form_type).to eq("10-K")
      end

      it "extracts accession_number" do
        expect(header.accession_number).to be_a(String)
        expect(header.accession_number).to include("00003")
      end

      it "extracts filer info" do
        expect(header.filers).to be_an(Array)
        expect(header.filers.length).to be >= 1
      end

      it "extracts filer CIK" do
        expect(header.filer_cik).to be_a(String)
        expect(header.filer_cik).to include("320193")
      end

      it "extracts filer company name" do
        expect(header.filer_company).to eq(KNOWN_NAME)
      end

      it "extracts period of report" do
        expect(header.period_of_report).to be_a(String)
      end

      it "has raw text and to_s" do
        expect(header.raw_text).to be_a(String)
        expect(header.raw_text.length).to be > 0
        expect(header.to_s).to match(/FilingHeader/)
      end
    end

    describe "Filing#sgml and sections", vcr: { cassette_name: "aapl/filing_text" } do
      it "downloads SGML text" do
        expect(tenk.sgml).to be_a(String)
        expect(tenk.sgml.length).to be > 0
      end

      it "extracts period_of_report" do
        expect(tenk.period_of_report).to be_a(String)
      end

      it "extracts section_markers (may be empty for iXBRL filings)" do
        markers = tenk.section_markers
        expect(markers).to be_a(Hash)
      end

      it "extracts sections (may be empty for iXBRL filings)" do
        sections = tenk.sections
        expect(sections).to be_a(Hash)
      end
    end

    describe "FilingHomepage", vcr: { cassette_name: "aapl/filing_homepage" } do
      subject(:homepage) { tenk.homepage }

      it "fetches the homepage" do
        expect(homepage).to be_a(Edgar::FilingHomepage)
        expect(homepage.url).to be_a(String)
      end

      it "parses attachments" do
        expect(homepage.attachments).to be_a(Edgar::Attachments)
        expect(homepage.attachments.length).to be > 0
      end

      it "identifies documents" do
        expect(homepage.documents).to be_an(Array)
        expect(homepage.documents.length).to be > 0
      end

      it "identifies datafiles (XML)" do
        expect(homepage.datafiles).to be_an(Array)
      end

      it "identifies primary_documents" do
        expect(homepage.primary_documents).to be_an(Array)
      end

      it "finds primary HTML document" do
        expect(homepage.primary_html_document).to be_a(Edgar::Attachment).or be_nil
      end

      it "finds primary XML document" do
        expect(homepage.primary_xml_document).to be_a(Edgar::Attachment).or be_nil
      end

      it "finds XBRL document" do
        expect(homepage.xbrl_document).to be_a(Edgar::Attachment).or be_nil
      end

      it "extracts period of report" do
        por = homepage.period_of_report
        expect(por).to be_a(String) if por
      end

      it "extracts filers" do
        expect(homepage.filers).to be_an(Array)
      end
    end

    describe "Filing#html and #xml", vcr: { cassette_name: "aapl/filing_documents" } do
      it "downloads primary HTML document" do
        html = tenk.html
        expect(html).to be_a(String)
      end

      it "downloads primary XML document" do
        xml = tenk.xml
        expect(xml).to be_a(String)
      end
    end

    describe "Attachments", vcr: { cassette_name: "aapl/filing_homepage" } do
      subject(:attachments) { tenk.attachments }

      it "is enumerable" do
        expect(attachments).to respond_to(:each)
        expect(attachments).to respond_to(:map)
      end

      it "accesses by index" do
        expect(attachments[0]).to be_a(Edgar::Attachment).or be_nil
      end

      it "identifies exhibits, reports, statements" do
        expect(attachments.exhibits).to be_an(Array)
        expect(attachments.reports).to be_an(Array)
        expect(attachments.statements).to be_an(Array)
      end

      describe "first Attachment" do
        subject(:attachment) { attachments.first }

        it "has a sequence number" do
          expect(attachment.sequence_number).to be_a(Integer)
        end

        it "has an extension" do
          expect(attachment.extension).to be_a(String)
        end

        it "classifies content types" do
          expect([true, false]).to include(attachment.text?)
          expect([true, false]).to include(attachment.xml?)
          expect([true, false]).to include(attachment.html?)
          expect([true, false]).to include(attachment.binary?)
          expect([true, false]).to include(attachment.empty?)
        end

        it "has display_description" do
          expect(attachment.display_description).to be_a(String)
        end

        it "formats to_s" do
          expect(attachment.to_s).to be_a(String)
        end
      end

      describe "Filing exhibits/delegation" do
        it "delegates to attachments" do
          expect(tenk.exhibits).to be_an(Array)
          expect(tenk.reports).to be_an(Array)
          expect(tenk.statements).to be_an(Array)
        end
      end
    end

    describe "XBRL", vcr: { cassette_name: "aapl/xbrl_instance" } do
      subject(:xbrl) { tenk.xbrl }

      before do
        skip "No XBRL document found" unless tenk.homepage.xbrl_document
      end

      it "returns an XBRL object" do
        expect(xbrl).to be_a(Edgar::XBRL::XBRL)
      end

      it "has context refs" do
        expect(xbrl.context_refs).to be_an(Array)
      end

      it "has facts" do
        expect(xbrl.facts).to be_an(Array)
        if xbrl.facts.any?
          expect(xbrl.facts.first).to have_key(:name)
          expect(xbrl.facts.first).to have_key(:value)
        end
      end

      it "has units" do
        expect(xbrl.units).to be_an(Array)
      end

      it "has financial_concepts" do
        expect(xbrl.financial_concepts).to be_an(Array)
      end

      it "formats to_s" do
        expect(xbrl.to_s).to match(/XBRL/)
      end
    end
  end

  # ---------------------------------------------------------------
  # DataObjects dispatch
  # ---------------------------------------------------------------
  context "DataObjects dispatch" do
    describe "DataObjects.for with known form types" do
      it "returns TenK for 10-K" do
        filing = build_filing(form: "10-K")
        obj = Edgar::DataObjects.for(filing)
        expect(obj).to be_a(Edgar::DataObjects::TenK)
        expect(obj.form_type).to eq("10-K")
        expect(obj.company_name).to eq(KNOWN_NAME)
        expect(obj.filing_date).to be_a(Date)
        expect(obj.accession_number).to be_a(String)
        expect(obj.to_s).to match(/TenK/)
      end

      it "returns TenQ for 10-Q" do
        filing = build_filing(form: "10-Q")
        obj = Edgar::DataObjects.for(filing)
        expect(obj).to be_a(Edgar::DataObjects::TenQ)
        expect(obj.to_s).to match(/TenQ/)
      end

      it "returns Form8K for 8-K" do
        filing = build_filing(form: "8-K")
        obj = Edgar::DataObjects.for(filing)
        expect(obj).to be_a(Edgar::DataObjects::Form8K)
      end

      it "returns Form4 for Form 4" do
        filing = build_filing(form: "4")
        obj = Edgar::DataObjects.for(filing)
        expect(obj).to be_a(Edgar::DataObjects::Form4)
      end

      it "returns Base for unknown form" do
        filing = build_filing(form: "S-1")
        obj = Edgar::DataObjects.for(filing)
        expect(obj).to be_a(Edgar::DataObjects::Base)
      end

      it "returns Schedule13D for SC 13D" do
        filing = build_filing(form: "SC 13D")
        obj = Edgar::DataObjects.for(filing)
        expect(obj).to be_a(Edgar::DataObjects::Schedule13D)
      end
    end

    describe "TenK with real filing data", vcr: { cassette_name: "aapl/filing_lookup" } do
      let(:company) { Edgar::Company.new(cik: KNOWN_CIK) }
      let(:tenk_filing) do
        recent = company.data.recent_filings
        idx = (recent["form"] || []).index("10-K")
        next unless idx

        Edgar::Filing.new(
          cik: KNOWN_CIK, company: KNOWN_NAME, form: "10-K",
          filing_date: recent["filingDate"][idx],
          accession_number: recent["accessionNumber"][idx]
        )
      end

      before { skip "No 10-K filings found" unless tenk_filing }

      subject(:obj) { Edgar::DataObjects.for(tenk_filing) }

      it "has sections from SGML (may be empty for iXBRL)", vcr: { cassette_name: "aapl/filing_text" } do
        expect(obj.items).to be_a(Hash)
      end

      it "has business section (may be nil for iXBRL)", vcr: { cassette_name: "aapl/filing_text" } do
        expect(obj.business).to be_a(String).or be_nil
      end

      it "has financial_statements (may be nil for iXBRL)", vcr: { cassette_name: "aapl/filing_text" } do
        expect(obj.financial_statements).to be_a(String).or be_nil
      end

      it "has exhibits", vcr: { cassette_name: "aapl/filing_homepage" } do
        expect(obj.exhibits).to be_an(Array)
      end
    end

    describe "Form4 transactions", vcr: { cassette_name: "aapl/filing_homepage" } do
      subject(:obj) { Edgar::DataObjects.for(build_filing(form: "4")) }

      it "returns transactions as an Array (may be empty when no XBRL)" do
        expect(obj.transactions).to be_an(Array)
      end

      it "returns issuer_cik" do
        expect(obj.issuer_cik).to eq(KNOWN_CIK)
      end
    end

    describe "Schedule13D beneficial_owner", vcr: { cassette_name: "aapl/filing_text" } do
      subject(:obj) { Edgar::DataObjects.for(build_filing(form: "SC 13D")) }

      it "reads from SEC header" do
        sgml = <<~SGML
          <SEC-HEADER>
          FILER:
          	COMPANY DATA:
          		COMPANY CONFORMED NAME: Activist Investor
          		CENTRAL INDEX KEY: 0000123456
          </SEC-HEADER>
        SGML
        stub_request(:get, obj.filing.text_url).to_return(status: 200, body: sgml)
        owner = obj.beneficial_owner
        expect(owner["COMPANY DATA COMPANY CONFORMED NAME"]).to eq("Activist Investor")
      end
    end
  end

  # ---------------------------------------------------------------
  # Filings collection
  # ---------------------------------------------------------------
  context "Filings collection (constructed from recent submissions)", vcr: { cassette_name: "aapl/submissions" } do
    let(:all_filings) do
      company = Edgar::Company.new(cik: KNOWN_CIK)
      data = company.data
      recent = data.recent_filings
      forms = recent["form"] || []
      dates = recent["filingDate"] || []
      accs = recent["accessionNumber"] || []
      entries = forms.each_with_index.filter_map do |f, i|
        { cik: KNOWN_CIK, company: KNOWN_NAME, form: f,
          filing_date: dates[i], accession_number: accs[i] }
      end
      Edgar::Filings.new(entries)
    end

    before do
      skip "No filings in recent submissions data" if all_filings.empty?
    end

    describe "Filings#latest" do
      it "returns the most recent filing" do
        latest = all_filings.latest
        expect(latest).to be_a(Edgar::Filing)
      end

      it "returns n most recent as Filings" do
        latest = all_filings.latest(3)
        expect(latest).to be_a(Edgar::Filings)
        expect(latest.length).to be <= 3
      end
    end

    describe "Filings#head and #tail" do
      it "returns first N filings" do
        expect(all_filings.head(3).length).to be <= 3
      end

      it "returns last N filings" do
        expect(all_filings.tail(3).length).to be <= 3
      end
    end

    describe "Filings#filter" do
      it "filters by form, including amendments by default" do
        filtered = all_filings.filter(form: "10-K")
        expect(filtered.length).to be >= 1
        filtered.each { |f| expect(f.form).to match(%r{\A10-K(/A)?\z}) }
      end

      it "filters by CIK" do
        filtered = all_filings.filter(cik: KNOWN_CIK)
        expect(filtered.length).to eq(all_filings.length)
      end

      it "filters by filing_date" do
        date = all_filings.first.filing_date
        filtered = all_filings.filter(filing_date: date)
        expect(filtered.length).to be >= 1
        filtered.each { |f| expect(f.filing_date).to eq(date) }
      end

      it "filters by array of forms, including amendments by default" do
        filtered = all_filings.filter(form: %w[10-K 10-Q])
        expect(filtered.length).to be >= 2
        filtered.each { |f| expect(f.form).to match(%r{\A(10-K|10-Q)(/A)?\z}) }
      end

      it "excludes amendments when amendments: false" do
        unfiltered = all_filings.filter(form: "10-K")
        amendments = unfiltered.filter(form: "10-K/A")
        if amendments.any?
          no_amendments = unfiltered.filter(form: "10-K", amendments: false)
          expect(no_amendments.length).to be < unfiltered.length
        end
      end
    end

    describe "Filings#filter by date range" do
      it "filters with date_start" do
        start_date = Date.new(2024, 1, 1)
        filtered = all_filings.filter(date_start: start_date)
        expect(filtered.length).to be <= all_filings.length
        filtered.each { |f| expect(f.filing_date).to be >= start_date }
      end

      it "filters with date_end" do
        end_date = Date.new(2024, 6, 30)
        filtered = all_filings.filter(date_end: end_date)
        expect(filtered.length).to be <= all_filings.length
        filtered.each { |f| expect(f.filing_date).to be <= end_date }
      end
    end

    describe "Filings#paginate" do
      let(:page_size) { 10 }

      it "returns first page" do
        page = all_filings.page(1, per_page: page_size)
        expect(page.length).to be <= page_size
      end

      it "navigates to next page" do
        page1 = all_filings.page(1, per_page: page_size)
        page2 = page1.next_page
        expect(page2).to be_a(Edgar::Filings)
        expect(page2.first.filing_date).to be <= page1.first.filing_date if page2.any?
      end
    end

    describe "Filings#[]" do
      it "accesses by integer index" do
        expect(all_filings[0]).to be_a(Edgar::Filing)
      end

      it "accesses by accession number" do
        acc = all_filings.first.accession_number
        expect(all_filings[acc]).to be_a(Edgar::Filing)
        expect(all_filings[acc].accession_number).to eq(acc)
      end

      it "returns nil for out-of-range" do
        expect(all_filings[9999]).to be_nil
      end

      it "returns nil for unknown accession" do
        expect(all_filings["NONEXISTENT"]).to be_nil
      end
    end

    describe "Filings#group_by_form" do
      it "groups filings by form type" do
        groups = all_filings.group_by_form
        expect(groups).to be_a(Hash)
        expect(groups.keys).to include("10-K")
      end
    end

    describe "Filings#to_hashes" do
      it "converts to array of hashes" do
        hashes = all_filings.to_hashes
        expect(hashes).to be_an(Array)
        expect(hashes.first).to have_key(:cik)
        expect(hashes.first).to have_key(:form)
        expect(hashes.first).to have_key(:filing_date)
      end
    end

    describe "Filings#summary" do
      it "returns summary stats" do
        summary = all_filings.summary
        expect(summary).to have_key(:count)
        expect(summary).to have_key(:date_range)
        expect(summary).to have_key(:form_counts)
        expect(summary[:count]).to be > 0
      end
    end

    describe "Filings#sample" do
      it "returns random filings" do
        samp = all_filings.sample(2)
        expect(samp.length).to eq(2)
      end
    end

    describe "Filings#each and Enumerable" do
      it "iterates over filings" do
        count = 0
        all_filings.each { |_f| count += 1 }
        expect(count).to eq(all_filings.length)
      end

      it "supports map" do
        forms = all_filings.map(&:form)
        expect(forms).to all(be_a(String))
      end
    end
  end

  # ---------------------------------------------------------------
  # FilingIndex
  # ---------------------------------------------------------------
  context "FilingIndex", vcr: { cassette_name: "aapl/index_recent" } do
    describe "FilingIndex.for" do
      it "parses entries from a recent quarterly index" do
        entries = Edgar::FilingIndex.for(2025, 1)
        expect(entries).to be_an(Array)
        expect(entries.length).to be > 0
        entry = entries.first
        expect(entry).to respond_to(:form)
        expect(entry).to respond_to(:company)
        expect(entry).to respond_to(:cik)
        expect(entry).to respond_to(:filing_date)
        expect(entry).to respond_to(:accession_number)
      end
    end

    describe "Filings.from_quarter" do
      it "loads filings from quarterly index" do
        filings = Edgar::Filings.from_quarter(2025, 1)
        expect(filings).to be_a(Edgar::Filings)
        expect(filings.length).to be > 0
      end
    end
  end

  # ---------------------------------------------------------------
  # Edgar module-level API
  # ---------------------------------------------------------------
  context "Edgar module-level API" do
    it "returns version string" do
      expect(Edgar.version).to eq("0.1.0")
    end

    it "has an http_client" do
      expect(Edgar.http_client).to be_a(Edgar::HTTPClient)
    end

    it "resets the client" do
      old = Edgar.http_client
      Edgar.reset!
      expect(Edgar.http_client).not_to be(old)
    end

    it "get_entity creates Entity by CIK" do
      entity = Edgar.get_entity(KNOWN_CIK)
      expect(entity).to be_a(Edgar::Entity)
      expect(entity.cik).to eq(KNOWN_CIK)
    end

    it "supports configure block" do
      Edgar.configure do |c|
        expect(c).to eq(Edgar)
      end
    end
  end
end
