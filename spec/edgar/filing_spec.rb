# frozen_string_literal: true

RSpec.describe Edgar::Filing do
  subject(:filing) { build_filing }

  describe "#initialize" do
    it "stores attributes" do
      expect(filing.cik).to eq(320_193)
      expect(filing.company).to eq("Apple Inc.")
      expect(filing.form).to eq("10-K")
      expect(filing.filing_date).to eq(Date.new(2024, 9, 28))
      expect(filing.accession_number).to eq("0000320193-24-000123")
    end

    it "parses string date" do
      f = build_filing(filing_date: "2024-09-28")
      expect(f.filing_date).to eq(Date.new(2024, 9, 28))
    end
  end

  describe "#all_ciks" do
    it "returns array with cik" do
      expect(filing.all_ciks).to eq([320_193])
    end
  end

  describe "#multi_entity?" do
    it "returns false" do
      expect(filing.multi_entity?).to be false
    end
  end

  describe "#filing_url" do
    it "returns the primary HTML document URL from the homepage" do
      html_with_doc = <<~HTML
        <html><body>
        <table class="tableFile">
          <tr><td>1</td><td>Report</td><td><a href="/data/320193/primary.htm">primary.htm</a></td><td>10-K</td><td>1 MB</td></tr>
        </table>
        </body></html>
      HTML
      stub_request(:get, filing.homepage_url).to_return(status: 200, body: html_with_doc)
      expect(filing.filing_url).to eq("https://www.sec.gov/data/320193/primary.htm")
    end

    it "falls back to text_url when no primary HTML document" do
      stub_request(:get, filing.homepage_url).to_return(status: 200, body: "<html></html>")
      expect(filing.filing_url).to eq(filing.text_url)
    end
  end

  describe "#homepage_url" do
    it "returns the homepage URL" do
      expect(filing.homepage_url).to eq("https://www.sec.gov/Archives/edgar/data/320193/0000320193-24-000123-index.html")
    end
  end

  describe "#text_url" do
    it "returns the filing text URL" do
      expect(filing.text_url).to eq("https://www.sec.gov/Archives/edgar/data/320193/000032019324000123/0000320193-24-000123.txt")
    end
  end

  describe "#base_dir" do
    it "returns base directory URL" do
      expect(filing.base_dir).to eq("https://www.sec.gov/Archives/edgar/data/320193/000032019324000123")
    end
  end

  describe "#header" do
    let(:sgml) do
      <<~SGML
        <SEC-HEADER>
        FORM TYPE: 10-K
        ACCESSION NUMBER: 0000320193-24-000123
        CONFORMED PERIOD OF REPORT: 20240928
        FILER:
        COMPANY DATA:
        COMPANY CONFORMED NAME: Apple Inc.
        CENTRAL INDEX KEY: 0000320193
        </SEC-HEADER>
      SGML
    end

    before do
      stub_request(:get, filing.text_url).to_return(status: 200, body: sgml)
    end

    it "parses the SEC header" do
      expect(filing.header).to be_a(Edgar::FilingHeader)
      expect(filing.header.form_type).to eq("10-K")
    end

    it "memoizes" do
      expect(filing.header).to equal(filing.header)
    end
  end

  describe "#period_of_report" do
    let(:sgml) do
      <<~SGML
        <SEC-HEADER>
        CONFORMED PERIOD OF REPORT: 20240928
        </SEC-HEADER>
      SGML
    end

    before do
      stub_request(:get, filing.text_url).to_return(status: 200, body: sgml)
    end

    it "returns from header" do
      expect(filing.period_of_report).to eq("2024-09-28")
    end
  end

  describe "#sgml" do
    it "fetches and returns filing text" do
      stub_request(:get, filing.text_url).to_return(status: 200, body: "Filing text content")
      expect(filing.sgml).to eq("Filing text content")
    end

    it "memoizes" do
      stub_request(:get, filing.text_url).to_return(status: 200, body: "content")
      expect(filing.sgml).to equal(filing.sgml)
    end

    it "handles fetch errors gracefully" do
      stub_request(:get, filing.text_url).to_return(status: 500)
      expect(filing.sgml).to eq("")
    end
  end

  describe "#text" do
    it "returns sgml text" do
      stub_request(:get, filing.text_url).to_return(status: 200, body: "text content")
      expect(filing.text).to eq("text content")
    end

    it "falls back to download_text_file when sgml_raw_text fails" do
      stub_request(:get, filing.text_url).to_return(status: 500)
      expect(filing.text).to eq("")
    end
  end

  describe "#homepage" do
    it "returns a FilingHomepage" do
      stub_request(:get, filing.homepage_url).to_return(status: 200, body: "<html></html>")
      expect(filing.homepage).to be_a(Edgar::FilingHomepage)
    end

    it "returns empty homepage on error" do
      stub_request(:get, filing.homepage_url).to_return(status: 500)
      homepage = filing.homepage
      expect(homepage.attachments.length).to eq(0)
    end

    it "returns empty homepage on unexpected error" do
      allow(Edgar::FilingHomepage).to receive(:new).and_wrap_original do |method, *args|
        args.first == filing.homepage_url ? raise("boom") : method.call(*args)
      end
      homepage = filing.homepage
      expect(homepage.attachments.length).to eq(0)
    end
  end

  describe "#html" do
    it "returns empty string when no primary html" do
      stub_request(:get, filing.homepage_url).to_return(status: 200, body: "<html></html>")
      expect(filing.html).to eq("")
    end

    it "returns empty string when download fails" do
      html_with_doc = <<~HTML
        <html><body>
        <table class="tableFile">
          <tr><td>1</td><td>Report</td><td><a href="/data/file.htm">file.htm</a></td><td>10-K</td><td>1 MB</td></tr>
        </table>
        </body></html>
      HTML
      stub_request(:get, filing.homepage_url).to_return(status: 200, body: html_with_doc)
      stub_request(:get, "https://www.sec.gov/data/file.htm").to_return(status: 500)
      expect(filing.html).to eq("")
    end
  end

  describe "#xml" do
    it "returns empty string when no primary xml" do
      stub_request(:get, filing.homepage_url).to_return(status: 200, body: "<html></html>")
      expect(filing.xml).to eq("")
    end
  end

  describe "#attachments" do
    it "returns attachments from homepage" do
      stub_request(:get, filing.homepage_url).to_return(status: 200, body: "<html></html>")
      expect(filing.attachments).to be_a(Edgar::Attachments)
    end
  end

  describe "#exhibits" do
    it "delegates to attachments" do
      stub_request(:get, filing.homepage_url).to_return(status: 200, body: "<html></html>")
      expect(filing.exhibits).to be_an(Array)
    end
  end

  describe "#reports" do
    it "delegates to attachments" do
      stub_request(:get, filing.homepage_url).to_return(status: 200, body: "<html></html>")
      expect(filing.reports).to be_an(Array)
    end
  end

  describe "#statements" do
    it "delegates to attachments" do
      stub_request(:get, filing.homepage_url).to_return(status: 200, body: "<html></html>")
      expect(filing.statements).to be_an(Array)
    end
  end

  describe "#xbrl" do
    it "returns nil when no xbrl document" do
      stub_request(:get, filing.homepage_url).to_return(status: 200, body: "<html></html>")
      expect(filing.xbrl).to be_nil
    end

    it "returns XBRL instance when xbrl document exists" do
      html_with_xbrl = <<~HTML
        <html><body>
        <table class="tableFile">
          <tr><td>1</td><td>XBRL</td><td><a href="/data/320193/file.xml">file.xml</a></td><td>EX-101.INS</td><td>1 MB</td></tr>
        </table>
        </body></html>
      HTML
      stub_request(:get, filing.homepage_url).to_return(status: 200, body: html_with_xbrl)
      stub_request(:get, "https://www.sec.gov/data/320193/file.xml").to_return(status: 200,
                                                                               body: "<xbrl><context id='c1'><period><instant>2024-09-28</instant></period></context></xbrl>")
      result = filing.xbrl
      expect(result).to be_a(Edgar::XBRL::XBRL)
      expect(result.context_refs.length).to eq(1)
    end
  end

  describe "#obj" do
    it "returns a DataObjects wrapper" do
      result = filing.obj
      expect(result).to be_a(Edgar::DataObjects::TenK)
    end
  end

  describe "#accession_no" do
    it "aliases accession_number" do
      expect(filing.accession_no).to eq(filing.accession_number)
    end
  end

  describe "#markdown" do
    it "strips HTML tags" do
      stub_request(:get, filing.text_url).to_return(status: 200, body: "<p>Hello</p>")
      expect(filing.markdown).to eq("Hello")
    end

    it "returns empty string when no sgml" do
      stub_request(:get, filing.text_url).to_return(status: 500)
      expect(filing.markdown).to eq("")
    end
  end

  describe "#section_markers" do
    it "extracts section markers" do
      stub_request(:get, filing.text_url).to_return(status: 200, body: "Item 1. Business\nItem 1A. Risk Factors")
      markers = filing.section_markers
      expect(markers["1"]).to eq("Business")
      expect(markers["1A"]).to eq("Risk Factors")
    end
  end

  describe "#sections" do
    it "finds sections in text" do
      stub_request(:get, filing.text_url).to_return(status: 200, body: "Item 1. Business\nItem 1A. Risk Factors")
      sections = filing.sections
      expect(sections["1"]).to eq("Business")
    end
  end

  describe "#to_s" do
    it "formats the filing" do
      expect(filing.to_s).to eq("#<Filing 10-K Apple Inc. 2024-09-28 0000320193-24-000123>")
    end
  end
end
