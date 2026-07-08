# frozen_string_literal: true

RSpec.describe Edgar::FilingHomepage do
  subject(:homepage) { described_class.new(url, soup) }

  let(:url) { "https://www.sec.gov/Archives/edgar/data/320193/0000320193-24-000123-index.html" }

  let(:html) do
    <<~HTML
      <html>
      <body>
        <div class="companyInfo">Apple Inc.</div>
        <div class="mailer">Cupertino, CA</div>
        Period of Report: 20240928
        <table class="tableFile">
          <tr>
            <td class="header">Seq</td>
            <td>Description</td>
            <td>Document</td>
            <td>Type</td>
            <td>Size</td>
          </tr>
          <tr>
            <td>1</td>
            <td>Annual Report</td>
            <td><a href="/Archives/edgar/data/320193/000032019324000123/a10k.htm">a10k.htm</a></td>
            <td>10-K</td>
            <td>10 MB</td>
          </tr>
          <tr>
            <td>2</td>
            <td>XBRL</td>
            <td><a href="/Archives/edgar/data/320193/000032019324000123/aapl-20240928.xml">aapl-20240928.xml</a></td>
            <td>EX-101.INS</td>
            <td>5 MB</td>
          </tr>
          <tr>
            <td>3</td>
            <td>Exhibit</td>
            <td><a href="https://www.sec.gov/Archives/edgar/data/320193/000032019324000123/ex10.htm">ex10.htm</a></td>
            <td>EX-10</td>
            <td>1 MB</td>
          </tr>
          <tr>
            <td>4</td>
            <td>Relative Link</td>
            <td><a href="relfile.txt">relfile.txt</a></td>
            <td>EX-99</td>
            <td>1 KB</td>
          </tr>
        </table>
      </body>
      </html>
    HTML
  end

  let(:soup) { Nokogiri::HTML(html) }

  describe ".empty" do
    it "returns an empty homepage" do
      empty = described_class.empty
      expect(empty.attachments.length).to eq(0)
    end
  end

  describe "#documents" do
    it "returns text and html attachments" do
      expect(homepage.documents.length).to eq(3)
    end
  end

  describe "#datafiles" do
    it "returns xml attachments" do
      expect(homepage.datafiles.length).to eq(1)
    end
  end

  describe "#primary_documents" do
    it "returns documents with lowest sequence" do
      docs = homepage.primary_documents
      expect(docs.length).to eq(1)
      expect(docs.first.document).to eq("a10k.htm")
    end
  end

  describe "#primary_html_document" do
    it "returns first html document" do
      doc = homepage.primary_html_document
      expect(doc.document).to eq("a10k.htm")
    end

    it "returns nil when no html" do
      empty = described_class.empty
      expect(empty.primary_html_document).to be_nil
    end
  end

  describe "#primary_xml_document" do
    it "returns first xml document" do
      doc = homepage.primary_xml_document
      expect(doc.document).to eq("aapl-20240928.xml")
    end
  end

  describe "#xbrl_document" do
    it "returns EX-101.INS document" do
      doc = homepage.xbrl_document
      expect(doc.document_type).to eq("EX-101.INS")
    end

    it "falls back to _htm.xml when no EX-101.INS" do
      no_ins_html = <<~HTML
        <html><body>
        <table class="tableFile">
          <tr><td class="header">Seq</td><td>Description</td><td>Document</td><td>Type</td></tr>
          <tr><td>10</td><td>Data</td><td><a href="/data/123/foo_htm.xml">foo_htm.xml</a></td><td>XML</td></tr>
        </table>
        </body></html>
      HTML
      hp = described_class.new("", Nokogiri::HTML(no_ins_html))
      doc = hp.xbrl_document
      expect(doc).to be_a(Edgar::Attachment)
      expect(doc.document).to end_with("_htm.xml")
    end
  end

  describe "#period_of_report" do
    it "extracts from text" do
      expect(homepage.period_of_report).to eq("20240928")
    end

    it "returns nil when not found" do
      empty = described_class.empty
      expect(empty.period_of_report).to be_nil
    end
  end

  describe "#filers" do
    it "returns filer info from divs" do
      filers = homepage.filers
      expect(filers.length).to eq(2)
    end
  end

  describe "relative URLs" do
    it "resolves relative hrefs via URI.join" do
      rel = homepage.attachments.find { |a| a.document == "relfile.txt" }
      expect(rel.url).to eq("https://www.sec.gov/Archives/edgar/data/320193/relfile.txt")
    end
  end

  describe "#to_s" do
    it "includes the URL" do
      expect(homepage.to_s).to include(url)
    end
  end

  describe "fetching" do
    it "fetches HTML when soup not provided" do
      stub_request(:get, url).to_return(status: 200,
                                        body: "<html><body><table class=\"tableFile\"></table></body></html>")
      hp = described_class.new(url)
      expect(hp.attachments.length).to eq(0)
    end

    it "handles fetch errors" do
      stub_request(:get, url).to_return(status: 500)
      hp = described_class.new(url)
      expect(hp.attachments.length).to eq(0)
    end
  end
end
