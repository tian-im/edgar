# frozen_string_literal: true

RSpec.describe Edgar::DataObjects do
  let(:filing) { build_filing }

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
      stub_request(:get, filing.filing_url).to_return(status: 200, body: "Item 1. Business")
      expect(obj.items).to be_a(Hash)
    end

    it "accesses business section" do
      stub_request(:get, filing.filing_url).to_return(status: 200, body: "Item 1. Business")
      expect(obj.business).to eq("Business")
    end

    it "accesses risk factors" do
      stub_request(:get, filing.filing_url).to_return(status: 200, body: "Item 1A. Risk Factors")
      expect(obj.risk_factors).to eq("Risk Factors")
    end

    it "accesses financial statements" do
      stub_request(:get, filing.filing_url).to_return(status: 200, body: "Item 8. Financial Statements")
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
      stub_request(:get, obj.filing.filing_url).to_return(status: 200, body: "Item 1. Financial Statements")
      expect(obj.financial_statements).to eq("Financial Statements")
    end

    it "returns legal_proceedings" do
      stub_request(:get, obj.filing.filing_url).to_return(status: 200, body: "Item 1. Legal")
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
      stub_request(:get, obj.filing.filing_url).to_return(status: 200, body: "text")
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
      stub_request(:get, obj.filing.filing_url).to_return(status: 200, body: sgml)
      owner = obj.beneficial_owner
      expect(owner["COMPANY DATA COMPANY CONFORMED NAME"]).to eq("Activist Investor")
    end
  end

  describe Edgar::DataObjects::Schedule13G do
    subject(:obj) { described_class.new(build_filing(form: "SC 13G")) }

    it "returns beneficial_owner" do
      sgml = "<SEC-HEADER>\nFILER:\n\tCOMPANY DATA:\n\t\tCOMPANY CONFORMED NAME: Big Holder\n\t\tCENTRAL INDEX KEY: 0000789012\n</SEC-HEADER>"
      stub_request(:get, obj.filing.filing_url).to_return(status: 200, body: sgml)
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
      expect(obj.business).to be_nil
    end

    it "returns risk_factors" do
      expect(obj.risk_factors).to be_nil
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
end
