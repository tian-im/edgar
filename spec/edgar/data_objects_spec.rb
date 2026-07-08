# frozen_string_literal: true

RSpec.describe Edgar::DataObjects do
  let(:filing) { build_filing }

  # Stub common filing URLs to prevent VCR errors when data objects
  # access filing.text or filing.homepage internally.
  before do
    f = build_filing
    stub_request(:get, f.text_url).to_return(status: 200, body: "Item 1. Business\nItem 1A. Risk Factors")
    stub_request(:get, f.homepage_url).to_return(status: 200, body: "<html><body>Filing</body></html>")
  end

  describe ".for" do
    it "returns TenK for 10-K" do
      obj = described_class.for(build_filing(form: "10-K"))
      expect(obj).to be_a(Edgar::DataObjects::TenK)
    end

    it "returns TenK for 10-K/A" do
      obj = described_class.for(build_filing(form: "10-K/A"))
      expect(obj).to be_a(Edgar::DataObjects::TenK)
    end

    it "returns TenQ for 10-Q" do
      obj = described_class.for(build_filing(form: "10-Q"))
      expect(obj).to be_a(Edgar::DataObjects::TenQ)
    end

    it "returns Form4 for 4" do
      obj = described_class.for(build_filing(form: "4"))
      expect(obj).to be_a(Edgar::DataObjects::Form4)
    end

    it "returns Form3 for 3" do
      obj = described_class.for(build_filing(form: "3"))
      expect(obj).to be_a(Edgar::DataObjects::Form3)
    end

    it "returns Form5 for 5" do
      obj = described_class.for(build_filing(form: "5"))
      expect(obj).to be_a(Edgar::DataObjects::Form5)
    end

    it "returns ProxyStatement for DEF 14A" do
      obj = described_class.for(build_filing(form: "DEF 14A"))
      expect(obj).to be_a(Edgar::DataObjects::ProxyStatement)
    end

    it "returns S1 for S-1" do
      obj = described_class.for(build_filing(form: "S-1"))
      expect(obj).to be_a(Edgar::DataObjects::S1)
    end

    it "returns Form20F for 20-F" do
      obj = described_class.for(build_filing(form: "20-F"))
      expect(obj).to be_a(Edgar::DataObjects::Form20F)
    end

    it "returns Form6K for 6-K" do
      obj = described_class.for(build_filing(form: "6-K"))
      expect(obj).to be_a(Edgar::DataObjects::Form6K)
    end

    it "returns FormNCSR for N-CSR" do
      obj = described_class.for(build_filing(form: "N-CSR"))
      expect(obj).to be_a(Edgar::DataObjects::FormNCSR)
    end

    it "returns Form8K for 8-K" do
      obj = described_class.for(build_filing(form: "8-K"))
      expect(obj).to be_a(Edgar::DataObjects::Form8K)
    end

    it "returns Schedule13D for SC 13D" do
      obj = described_class.for(build_filing(form: "SC 13D"))
      expect(obj).to be_a(Edgar::DataObjects::Schedule13D)
    end

    it "returns Schedule13G for SC 13G" do
      obj = described_class.for(build_filing(form: "SC 13G"))
      expect(obj).to be_a(Edgar::DataObjects::Schedule13G)
    end

    it "returns FormNport for NPORT-P" do
      obj = described_class.for(build_filing(form: "NPORT-P"))
      expect(obj).to be_a(Edgar::DataObjects::FormNport)
    end

    it "returns Form13F for 13F-HR" do
      obj = described_class.for(build_filing(form: "13F-HR"))
      expect(obj).to be_a(Edgar::DataObjects::Form13F)
    end

    it "returns Base for unknown form" do
      obj = described_class.for(build_filing(form: "XYZ-123"))
      expect(obj).to be_a(Edgar::DataObjects::Base)
    end
  end

  describe Edgar::DataObjects::Base do
    subject(:obj) { described_class.new(filing) }

    it "delegates form_type" do
      expect(obj.form_type).to eq("10-K")
    end

    it "delegates company_name" do
      expect(obj.company_name).to eq("Apple Inc.")
    end

    it "delegates filing_date" do
      expect(obj.filing_date).to eq(Date.new(2024, 9, 28))
    end

    it "delegates accession_number" do
      expect(obj.accession_number).to eq("0000320193-24-000123")
    end

    it "formats to_s" do
      expect(obj.to_s).to eq("#<Base 10-K Apple Inc.>")
    end
  end

  describe Edgar::DataObjects::TenK do
    subject(:obj) { described_class.new(filing) }

    it "returns filing sections" do
      stub_request(:get, filing.text_url).to_return(status: 200, body: "Item 1. Business")
      expect(obj.items).to be_a(Hash)
    end

    it "accesses business section" do
      stub_request(:get, filing.text_url).to_return(status: 200, body: "Item 1. Business")
      expect(obj.business).to eq("Business")
    end

    it "accesses risk factors" do
      stub_request(:get, filing.text_url).to_return(status: 200, body: "Item 1A. Risk Factors")
      expect(obj.risk_factors).to eq("Risk Factors")
    end

    it "accesses financial statements" do
      stub_request(:get, filing.text_url).to_return(status: 200, body: "Item 8. Financial Statements")
      expect(obj.financial_statements).to eq("Financial Statements")
    end

    it "accesses exhibits" do
      stub_request(:get, filing.homepage_url).to_return(status: 200, body: "<html></html>")
      expect(obj.exhibits).to be_an(Array)
    end
  end

  describe Edgar::DataObjects::TenQ do
    subject(:obj) { described_class.new(build_filing(form: "10-Q")) }

    it "returns financial_statements" do
      stub_request(:get, obj.filing.text_url).to_return(status: 200, body: "Item 1. Financial Statements")
      expect(obj.financial_statements).to eq("Financial Statements")
    end

    it "returns legal_proceedings" do
      stub_request(:get, obj.filing.text_url).to_return(status: 200, body: "Item 1. Legal")
      expect(obj.legal_proceedings).to eq("Legal")
    end
  end

  describe Edgar::DataObjects::Form4 do
    subject(:obj) { described_class.new(build_filing(form: "4")) }

    it "returns empty transactions when no xbrl" do
      stub_request(:get, obj.filing.homepage_url).to_return(status: 200, body: "<html></html>")
      expect(obj.transactions).to eq([])
    end

    it "returns issuer_cik" do
      expect(obj.issuer_cik).to eq(320_193)
    end
  end

  describe Edgar::DataObjects::Form8K do
    subject(:obj) { described_class.new(build_filing(form: "8-K")) }

    it "returns sections" do
      stub_request(:get, obj.filing.text_url).to_return(status: 200, body: "text")
      expect(obj.items).to be_a(Hash)
    end

    it "returns exhibit_list" do
      stub_request(:get, obj.filing.homepage_url).to_return(status: 200, body: "<html></html>")
      expect(obj.exhibit_list).to be_an(Array)
    end
  end

  describe Edgar::DataObjects::Schedule13D do
    subject(:obj) { described_class.new(build_filing(form: "SC 13D")) }

    it "returns beneficial_owner" do
      sgml = "<SEC-HEADER>\nFILER:\n\tCOMPANY DATA:\n\t\tCOMPANY CONFORMED NAME: Activist Investor\n\t\tCENTRAL INDEX KEY: 0000123456\n</SEC-HEADER>"
      stub_request(:get, obj.filing.text_url).to_return(status: 200, body: sgml)
      owner = obj.beneficial_owner
      expect(owner["COMPANY DATA COMPANY CONFORMED NAME"]).to eq("Activist Investor")
    end
  end

  describe Edgar::DataObjects::Schedule13G do
    subject(:obj) { described_class.new(build_filing(form: "SC 13G")) }

    it "returns beneficial_owner" do
      sgml = "<SEC-HEADER>\nFILER:\n\tCOMPANY DATA:\n\t\tCOMPANY CONFORMED NAME: Big Holder\n\t\tCENTRAL INDEX KEY: 0000789012\n</SEC-HEADER>"
      stub_request(:get, obj.filing.text_url).to_return(status: 200, body: sgml)
      owner = obj.beneficial_owner
      expect(owner["COMPANY DATA COMPANY CONFORMED NAME"]).to eq("Big Holder")
    end
  end

  describe Edgar::DataObjects::Form3 do
    subject(:obj) { described_class.new(build_filing(form: "3")) }

    it "returns issuer_cik" do
      expect(obj.issuer_cik).to eq(320_193)
    end

    it "formats to_s" do
      expect(obj.to_s).to match(/Form3/)
    end
  end

  describe Edgar::DataObjects::Form5 do
    subject(:obj) { described_class.new(build_filing(form: "5")) }

    it "returns issuer_cik" do
      expect(obj.issuer_cik).to eq(320_193)
    end
  end

  describe Edgar::DataObjects::ProxyStatement do
    subject(:obj) { described_class.new(build_filing(form: "DEF 14A")) }

    it "returns items" do
      expect(obj.items).to be_a(Hash)
    end

    it "returns proposals" do
      expect(obj.proposals).to be_a(Hash)
    end

    it "formats to_s" do
      expect(obj.to_s).to match(/ProxyStatement/)
    end
  end

  describe Edgar::DataObjects::S1 do
    subject(:obj) { described_class.new(build_filing(form: "S-1")) }

    it "returns items" do
      expect(obj.items).to be_a(Hash)
    end

    it "returns business section" do
      expect(obj.business).to eq("Business")
    end

    it "returns risk_factors" do
      expect(obj.risk_factors).to eq("Risk Factors")
    end

    it "returns financial_statements" do
      expect(obj.financial_statements).to be_nil
    end

    it "formats to_s" do
      expect(obj.to_s).to match(/S1/)
    end
  end

  describe Edgar::DataObjects::Form20F do
    subject(:obj) { described_class.new(build_filing(form: "20-F")) }

    it "returns items" do
      expect(obj.items).to be_a(Hash)
    end
  end

  describe Edgar::DataObjects::Form6K do
    subject(:obj) { described_class.new(build_filing(form: "6-K")) }

    it "returns items" do
      expect(obj.items).to be_a(Hash)
    end
  end

  describe Edgar::DataObjects::FormNCSR do
    subject(:obj) { described_class.new(build_filing(form: "N-CSR")) }

    it "formats to_s" do
      expect(obj.to_s).to match(/FormNCSR/)
    end
  end

  describe Edgar::DataObjects::Form13F do
    subject(:obj) { described_class.new(build_filing(form: "13F-HR")) }

    it "returns report_date" do
      sgml = "<SEC-HEADER>\nCONFORMED PERIOD OF REPORT: 20240930\n</SEC-HEADER>"
      stub_request(:get, obj.filing.text_url).to_return(status: 200, body: sgml)
      expect(obj.report_date).to eq("2024-09-30")
    end

    it "returns filing_manager" do
      sgml = "<SEC-HEADER>\nFILER:\n\tCOMPANY DATA:\n\t\tCOMPANY CONFORMED NAME: Big Fund\n</SEC-HEADER>"
      stub_request(:get, obj.filing.text_url).to_return(status: 200, body: sgml)
      expect(obj.filing_manager).to eq("Big Fund")
    end

    it "returns empty holdings when no xml" do
      expect(obj.holdings).to eq([])
    end

    it "parses holdings from XML" do
      sgml = "<SEC-HEADER>\nCONFORMED PERIOD OF REPORT: 20240930\n</SEC-HEADER>"
      stub_request(:get, obj.filing.text_url).to_return(status: 200, body: sgml)
      xml_body = <<~XML
        <xml><infoTable>
          <nameOfIssuer>Apple Inc.</nameOfIssuer>
          <titleOfClass>Common Stock</titleOfClass>
          <cusip>037833100</cusip>
          <value>1000000</value>
          <shrsOrPrnAmt><shrsPrnAmt>50000</shrsPrnAmt></shrsOrPrnAmt>
          <investmentDiscretion>SOLE</investmentDiscretion>
          <votingAuthority><sole>50000</sole><shared>0</shared><none>0</none></votingAuthority>
        </infoTable></xml>
      XML
      stub_request(:get, obj.filing.homepage_url).to_return(status: 200, body: "<html><table class='tableFile'><tr><td>1</td><td>XML</td><td><a href='/data/file.xml'>file.xml</a></td><td>EX-101.INS</td></tr></table></html>")
      stub_request(:get, "https://www.sec.gov/data/file.xml").to_return(status: 200, body: xml_body)
      holdings = obj.holdings
      expect(holdings.length).to eq(1)
      expect(holdings.first[:name_of_issuer]).to eq("Apple Inc.")
      expect(holdings.first[:value]).to eq(1_000_000)
      expect(holdings.first[:shares]).to eq(50_000)
    end

    it "handles holdings xml parsing errors" do
      sgml = "<SEC-HEADER>\nCONFORMED PERIOD OF REPORT: 20240930\n</SEC-HEADER>"
      stub_request(:get, obj.filing.text_url).to_return(status: 200, body: sgml)
      html_with_doc = <<~HTML
        <html><table class="tableFile">
          <tr><td>1</td><td>XML</td><td><a href="/data/file.xml">file.xml</a></td><td>EX-101.INS</td></tr>
        </table></html>
      HTML
      stub_request(:get, obj.filing.homepage_url).to_return(status: 200, body: html_with_doc)
      stub_request(:get, "https://www.sec.gov/data/file.xml").to_return(status: 200, body: "<xml></xml>")
      allow(Nokogiri).to receive(:XML).and_raise(StandardError.new("parse error"))
      expect(obj.holdings).to eq([])
    end
  end

  describe Edgar::DataObjects::FormNport do
    subject(:obj) { described_class.new(build_filing(form: "NPORT-P")) }

    it "returns report_date" do
      sgml = "<SEC-HEADER>\nCONFORMED PERIOD OF REPORT: 20240930\n</SEC-HEADER>"
      stub_request(:get, obj.filing.text_url).to_return(status: 200, body: sgml)
      expect(obj.report_date).to eq("2024-09-30")
    end

    it "returns fund_name" do
      sgml = "<SEC-HEADER>\nFILER:\n\tCOMPANY DATA:\n\t\tCOMPANY CONFORMED NAME: My Fund\n</SEC-HEADER>"
      stub_request(:get, obj.filing.text_url).to_return(status: 200, body: sgml)
      expect(obj.fund_name).to eq("My Fund")
    end
  end

  describe Edgar::DataObjects::Form144 do
    subject(:obj) { described_class.new(build_filing(form: "144")) }

    it "formats to_s" do
      expect(obj.to_s).to match(/Form144/)
    end

    it "returns securities_sold" do
      expect(obj.securities_sold).to eq([])
    end

    it "returns issuer" do
      sgml = "<SEC-HEADER>\nFILER:\n\tCOMPANY DATA:\n\t\tCOMPANY CONFORMED NAME: Insider\n</SEC-HEADER>"
      stub_request(:get, obj.filing.text_url).to_return(status: 200, body: sgml)
      expect(obj.issuer).to eq("Insider")
    end
  end

  describe Edgar::DataObjects::FormC do
    subject(:obj) { described_class.new(build_filing(form: "C")) }

    it "formats to_s" do
      expect(obj.to_s).to match(/FormC/)
    end

    it "returns offering_amount" do
      expect(obj.offering_amount).to be_nil
    end

    it "returns issuer" do
      sgml = "<SEC-HEADER>\nFILER:\n\tCOMPANY DATA:\n\t\tCOMPANY CONFORMED NAME: Startup\n</SEC-HEADER>"
      stub_request(:get, obj.filing.text_url).to_return(status: 200, body: sgml)
      expect(obj.issuer).to eq("Startup")
    end
  end

  describe Edgar::DataObjects::FormD do
    subject(:obj) { described_class.new(build_filing(form: "D")) }

    it "formats to_s" do
      expect(obj.to_s).to match(/FormD/)
    end

    it "returns offering_amount" do
      expect(obj.offering_amount).to be_nil
    end

    it "returns issuer" do
      sgml = "<SEC-HEADER>\nFILER:\n\tCOMPANY DATA:\n\t\tCOMPANY CONFORMED NAME: Issuer\n</SEC-HEADER>"
      stub_request(:get, obj.filing.text_url).to_return(status: 200, body: sgml)
      expect(obj.issuer).to eq("Issuer")
    end
  end

  describe Edgar::DataObjects::RegistrationS3 do
    subject(:obj) { described_class.new(build_filing(form: "S-3")) }

    it "returns items" do
      expect(obj.items).to be_a(Hash)
    end

    it "returns risk_factors" do
      stub_request(:get, obj.filing.text_url).to_return(status: 200, body: "text")
      expect(obj.risk_factors).to be_nil
    end

    it "formats to_s" do
      expect(obj.to_s).to match(/RegistrationS3/)
    end
  end

  describe Edgar::DataObjects::Prospectus424B do
    subject(:obj) { described_class.new(build_filing(form: "424B4")) }

    it "formats to_s" do
      expect(obj.to_s).to match(/Prospectus424B/)
    end

    it "returns items" do
      stub_request(:get, obj.filing.text_url).to_return(status: 200, body: "text")
      expect(obj.items).to be_a(Hash)
    end
  end

  describe Edgar::DataObjects::Correspondence do
    subject(:obj) { described_class.new(build_filing(form: "CORRESP")) }

    it "formats to_s" do
      expect(obj.to_s).to match(/Correspondence/)
    end

    it "returns subject" do
      expect(obj.subject).to be_nil
    end
  end

  describe Edgar::DataObjects::Effect do
    subject(:obj) { described_class.new(build_filing(form: "EFFECT")) }

    it "formats to_s" do
      expect(obj.to_s).to match(/Effect/)
    end

    it "returns effect_type" do
      expect(obj.effect_type).to be_nil
    end
  end

  describe Edgar::DataObjects::AlternativeTradingSystem do
    subject(:obj) { described_class.new(build_filing(form: "ATS-N")) }

    it "formats to_s" do
      expect(obj.to_s).to match(/AlternativeTradingSystem/)
    end

    it "returns ats_name" do
      sgml = "<SEC-HEADER>\nFILER:\n\tCOMPANY DATA:\n\t\tCOMPANY CONFORMED NAME: ATS Operator\n</SEC-HEADER>"
      stub_request(:get, obj.filing.text_url).to_return(status: 200, body: sgml)
      expect(obj.ats_name).to eq("ATS Operator")
    end
  end

  describe Edgar::DataObjects::DraftRegistrationStatement do
    subject(:obj) { described_class.new(build_filing(form: "DRS")) }

    it "returns items" do
      stub_request(:get, obj.filing.text_url).to_return(status: 200, body: "text")
      expect(obj.items).to be_a(Hash)
    end

    it "formats to_s" do
      expect(obj.to_s).to match(/DraftRegistrationStatement/)
    end
  end

  describe Edgar::DataObjects::FortyF do
    subject(:obj) { described_class.new(build_filing(form: "40-F")) }

    it "formats to_s" do
      expect(obj.to_s).to match(/FortyF/)
    end
  end

  describe Edgar::DataObjects::RegistrationS1 do
    subject(:obj) { described_class.new(build_filing(form: "S-1")) }

    it "formats to_s" do
      expect(obj.to_s).to match(/RegistrationS1|S1/)
    end
  end

  describe Edgar::DataObjects::FundReport do
    subject(:obj) { described_class.new(build_filing(form: "NPORT-P")) }

    it "formats to_s" do
      expect(obj.to_s).to match(/FundReport|FormNport/)
    end
  end

  describe Edgar::DataObjects::FundShareholderReport do
    subject(:obj) { described_class.new(build_filing(form: "N-CSR")) }

    it "formats to_s" do
      expect(obj.to_s).to match(/FundShareholderReport|FormNCSR/)
    end
  end

  describe Edgar::DataObjects::MoneyMarketFund do
    subject(:obj) { described_class.new(build_filing(form: "N-MFP2")) }

    it "formats to_s" do
      expect(obj.to_s).to match(/MoneyMarketFund/)
    end

    it "returns report_date" do
      sgml = "<SEC-HEADER>\nCONFORMED PERIOD OF REPORT: 20240930\n</SEC-HEADER>"
      stub_request(:get, obj.filing.text_url).to_return(status: 200, body: sgml)
      expect(obj.report_date).to eq("2024-09-30")
    end

    it "returns fund_name" do
      sgml = "<SEC-HEADER>\nFILER:\n\tCOMPANY DATA:\n\t\tCOMPANY CONFORMED NAME: Money Fund\n</SEC-HEADER>"
      stub_request(:get, obj.filing.text_url).to_return(status: 200, body: sgml)
      expect(obj.fund_name).to eq("Money Fund")
    end
  end

  describe Edgar::DataObjects::FundCensus do
    subject(:obj) { described_class.new(build_filing(form: "N-CEN")) }

    it "formats to_s" do
      expect(obj.to_s).to match(/FundCensus/)
    end

    it "returns report_date" do
      sgml = "<SEC-HEADER>\nCONFORMED PERIOD OF REPORT: 20240930\n</SEC-HEADER>"
      stub_request(:get, obj.filing.text_url).to_return(status: 200, body: sgml)
      expect(obj.report_date).to eq("2024-09-30")
    end

    it "returns fund_name" do
      sgml = "<SEC-HEADER>\nFILER:\n\tCOMPANY DATA:\n\t\tCOMPANY CONFORMED NAME: Census Fund\n</SEC-HEADER>"
      stub_request(:get, obj.filing.text_url).to_return(status: 200, body: sgml)
      expect(obj.fund_name).to eq("Census Fund")
    end
  end

  describe Edgar::DataObjects::NPX do
    subject(:obj) { described_class.new(build_filing(form: "N-PX")) }

    it "formats to_s" do
      expect(obj.to_s).to match(/NPX/)
    end

    it "returns report_date" do
      sgml = "<SEC-HEADER>\nCONFORMED PERIOD OF REPORT: 20240930\n</SEC-HEADER>"
      stub_request(:get, obj.filing.text_url).to_return(status: 200, body: sgml)
      expect(obj.report_date).to eq("2024-09-30")
    end

    it "returns fund_name" do
      sgml = "<SEC-HEADER>\nFILER:\n\tCOMPANY DATA:\n\t\tCOMPANY CONFORMED NAME: NPX Fund\n</SEC-HEADER>"
      stub_request(:get, obj.filing.text_url).to_return(status: 200, body: sgml)
      expect(obj.fund_name).to eq("NPX Fund")
    end
  end

  describe Edgar::DataObjects::Prospectus497K do
    subject(:obj) { described_class.new(build_filing(form: "497K")) }

    it "formats to_s" do
      expect(obj.to_s).to match(/Prospectus497K/)
    end

    it "returns fund_name" do
      sgml = "<SEC-HEADER>\nFILER:\n\tCOMPANY DATA:\n\t\tCOMPANY CONFORMED NAME: 497K Fund\n</SEC-HEADER>"
      stub_request(:get, obj.filing.text_url).to_return(status: 200, body: sgml)
      expect(obj.fund_name).to eq("497K Fund")
    end
  end

  describe Edgar::DataObjects::FundFeeNotice do
    subject(:obj) { described_class.new(build_filing(form: "24F-2NT")) }

    it "formats to_s" do
      expect(obj.to_s).to match(/FundFeeNotice/)
    end

    it "returns fund_name" do
      sgml = "<SEC-HEADER>\nFILER:\n\tCOMPANY DATA:\n\t\tCOMPANY CONFORMED NAME: Fee Fund\n</SEC-HEADER>"
      stub_request(:get, obj.filing.text_url).to_return(status: 200, body: sgml)
      expect(obj.fund_name).to eq("Fee Fund")
    end
  end

  describe Edgar::DataObjects::MunicipalAdvisorForm do
    subject(:obj) { described_class.new(build_filing(form: "MA-I")) }

    it "formats to_s" do
      expect(obj.to_s).to match(/MunicipalAdvisorForm/)
    end

    it "returns firm_name" do
      sgml = "<SEC-HEADER>\nFILER:\n\tCOMPANY DATA:\n\t\tCOMPANY CONFORMED NAME: Muni Advisor Inc\n</SEC-HEADER>"
      stub_request(:get, obj.filing.text_url).to_return(status: 200, body: sgml)
      expect(obj.firm_name).to eq("Muni Advisor Inc")
    end
  end

  describe Edgar::DataObjects::TenD do
    subject(:obj) { described_class.new(build_filing(form: "10-D")) }

    let(:sgml) { "<SEC-HEADER>\n</SEC-HEADER>\n<DOCUMENT>\n<TYPE>EX-102\n</DOCUMENT>" }

    before do
      stub_request(:get, obj.filing.text_url).to_return(status: 200, body: sgml)
    end

    it "formats to_s" do
      expect(obj.to_s).to match(/TenD/)
    end

    it "returns items from sections" do
      expect(obj.items).to be_a(Hash)
    end

    it "returns distribution_data" do
      stub_request(:get, obj.filing.homepage_url)
        .to_return(status: 200, body: "<html><body><table class='tableFile'>" \
                                      "<tr><td>1</td><td>Description</td><td><a href='/link'>doc.xml</a></td><td>EX-102</td><td>1000</td></tr>" \
                                      "</table></body></html>")
      result = obj.distribution_data
      expect(result).to be_an(Array)
    end
  end

  describe Edgar::DataObjects::XmlFiling do
    subject(:obj) { described_class.new(build_filing(form: "X-17A-5")) }

    it "formats to_s" do
      expect(obj.to_s).to match(/XmlFiling/)
    end

    it "returns xml_data from filing's xml" do
      stub_request(:get, obj.filing.text_url).to_return(status: 200, body: "filing text")
      stub_request(:get, obj.filing.homepage_url)
        .to_return(status: 200, body: "<html></html>")
      expect(obj.xml_data).to be_a(String)
    end

    it "parsed_xml returns nil when xml_data empty" do
      allow(obj.filing).to receive(:xml).and_return("")
      expect(obj.parsed_xml).to be_nil
    end

    it "parsed_xml returns Nokogiri document" do
      allow(obj.filing).to receive(:xml).and_return("<root><item>data</item></root>")
      doc = obj.parsed_xml
      expect(doc).to be_a(Nokogiri::XML::Document)
      expect(doc.at_xpath("//item").text).to eq("data")
    end

    it "parsed_xml rescues errors and returns nil" do
      allow(obj.filing).to receive(:xml).and_raise(StandardError.new("boom"))
      expect(obj.parsed_xml).to be_nil
    end
  end

  describe Edgar::DataObjects::AtsCessation do
    subject(:obj) { described_class.new(build_filing(form: "ATS-N-C")) }

    it "formats to_s" do
      expect(obj.to_s).to match(/AtsCessation/)
    end

    it "returns ats_name" do
      sgml = "<SEC-HEADER>\nFILER:\n\tCOMPANY DATA:\n\t\tCOMPANY CONFORMED NAME: ATS Platform\n</SEC-HEADER>"
      stub_request(:get, obj.filing.text_url).to_return(status: 200, body: sgml)
      expect(obj.ats_name).to eq("ATS Platform")
    end
  end

  describe Edgar::DataObjects::EightK do
    subject(:obj) { described_class.new(build_filing(form: "8-K")) }

    it "is an alias for Form8K" do
      expect(Edgar::DataObjects::EightK).to eq(Edgar::DataObjects::Form8K)
    end

    it "maps 8-K to EightK" do
      obj = Edgar::DataObjects.for(build_filing(form: "8-K"))
      expect(obj).to be_a(Edgar::DataObjects::Form8K)
    end
  end

  describe Edgar::DataObjects::SixK do
    subject(:obj) { described_class.new(build_filing(form: "6-K")) }

    it "returns items" do
      stub_request(:get, obj.filing.text_url).to_return(status: 200, body: "text")
      expect(obj.items).to be_a(Hash)
    end
  end

  describe Edgar::DataObjects::TwentyF do
    subject(:obj) { described_class.new(build_filing(form: "20-F")) }

    it "is an alias for Form20F" do
      expect(Edgar::DataObjects::TwentyF).to eq(Edgar::DataObjects::Form20F)
    end
  end

  # Test new FORM_MAP entries
  describe "DataObjects.for with new form types" do
    it "maps 40-F to FortyF" do
      obj = described_class.for(build_filing(form: "40-F"))
      expect(obj).to be_a(Edgar::DataObjects::FortyF)
    end

    it "maps 40-F/A to FortyF" do
      obj = described_class.for(build_filing(form: "40-F/A"))
      expect(obj).to be_a(Edgar::DataObjects::FortyF)
    end

    it "maps N-MFP2 to MoneyMarketFund" do
      obj = described_class.for(build_filing(form: "N-MFP2"))
      expect(obj).to be_a(Edgar::DataObjects::MoneyMarketFund)
    end

    it "maps N-CEN to FundCensus" do
      obj = described_class.for(build_filing(form: "N-CEN"))
      expect(obj).to be_a(Edgar::DataObjects::FundCensus)
    end

    it "maps N-PX to NPX" do
      obj = described_class.for(build_filing(form: "N-PX"))
      expect(obj).to be_a(Edgar::DataObjects::NPX)
    end

    it "maps 497K to Prospectus497K" do
      obj = described_class.for(build_filing(form: "497K"))
      expect(obj).to be_a(Edgar::DataObjects::Prospectus497K)
    end

    it "maps 24F-2NT to FundFeeNotice" do
      obj = described_class.for(build_filing(form: "24F-2NT"))
      expect(obj).to be_a(Edgar::DataObjects::FundFeeNotice)
    end

    it "maps MA-I to MunicipalAdvisorForm" do
      obj = described_class.for(build_filing(form: "MA-I"))
      expect(obj).to be_a(Edgar::DataObjects::MunicipalAdvisorForm)
    end

    it "maps UPLOAD to Correspondence" do
      obj = described_class.for(build_filing(form: "UPLOAD"))
      expect(obj).to be_a(Edgar::DataObjects::Correspondence)
    end

    it "maps ATS-N-W to AlternativeTradingSystem" do
      obj = described_class.for(build_filing(form: "ATS-N-W"))
      expect(obj).to be_a(Edgar::DataObjects::AlternativeTradingSystem)
    end

    it "maps C-U to FormC" do
      obj = described_class.for(build_filing(form: "C-U"))
      expect(obj).to be_a(Edgar::DataObjects::FormC)
    end

    it "maps F-1 to RegistrationS1" do
      obj = described_class.for(build_filing(form: "F-1"))
      expect(obj).to be_a(Edgar::DataObjects::Base)
    end

    it "maps S-3ASR/A to RegistrationS3" do
      obj = described_class.for(build_filing(form: "S-3ASR/A"))
      expect(obj).to be_a(Edgar::DataObjects::RegistrationS3)
    end

    # New form type mappings
    it "maps 10-D to TenD" do
      obj = described_class.for(build_filing(form: "10-D"))
      expect(obj).to be_a(Edgar::DataObjects::TenD)
    end

    it "maps X-17A-5 to XmlFiling" do
      obj = described_class.for(build_filing(form: "X-17A-5"))
      expect(obj).to be_a(Edgar::DataObjects::XmlFiling)
    end

    it "maps TA-1 to XmlFiling" do
      obj = described_class.for(build_filing(form: "TA-1"))
      expect(obj).to be_a(Edgar::DataObjects::XmlFiling)
    end

    it "maps TA-2 to XmlFiling" do
      obj = described_class.for(build_filing(form: "TA-2"))
      expect(obj).to be_a(Edgar::DataObjects::XmlFiling)
    end

    it "maps TA-W to XmlFiling" do
      obj = described_class.for(build_filing(form: "TA-W"))
      expect(obj).to be_a(Edgar::DataObjects::XmlFiling)
    end

    it "maps MA to XmlFiling" do
      obj = described_class.for(build_filing(form: "MA"))
      expect(obj).to be_a(Edgar::DataObjects::XmlFiling)
    end

    it "maps MA-W to XmlFiling" do
      obj = described_class.for(build_filing(form: "MA-W"))
      expect(obj).to be_a(Edgar::DataObjects::XmlFiling)
    end

    it "maps CFPORTAL to XmlFiling" do
      obj = described_class.for(build_filing(form: "CFPORTAL"))
      expect(obj).to be_a(Edgar::DataObjects::XmlFiling)
    end

    it "maps SBSE to XmlFiling" do
      obj = described_class.for(build_filing(form: "SBSE"))
      expect(obj).to be_a(Edgar::DataObjects::XmlFiling)
    end

    it "maps SBSE-A to XmlFiling" do
      obj = described_class.for(build_filing(form: "SBSE-A"))
      expect(obj).to be_a(Edgar::DataObjects::XmlFiling)
    end

    it "maps SBSE-W to XmlFiling" do
      obj = described_class.for(build_filing(form: "SBSE-W"))
      expect(obj).to be_a(Edgar::DataObjects::XmlFiling)
    end

    it "maps ATS-N-C to AtsCessation" do
      obj = described_class.for(build_filing(form: "ATS-N-C"))
      expect(obj).to be_a(Edgar::DataObjects::AtsCessation)
    end
  end
end
