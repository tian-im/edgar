RSpec.describe Edgar::XBRL::XBRL do
  let(:xml) do
    <<~XML
      <?xml version="1.0" encoding="UTF-8"?>
      <xbrl xmlns="http://www.xbrl.org/2003/instance"
            xmlns:us-gaap="http://fasb.org/us-gaap/2024">
        <context id="c1">
          <entity>
            <identifier scheme="http://www.sec.gov/CIK">0000320193</identifier>
          </entity>
          <period>
            <startDate>2023-09-30</startDate>
            <endDate>2024-09-28</endDate>
          </period>
        </context>
        <context id="c2">
          <entity>
            <identifier scheme="http://www.sec.gov/CIK">0000320193</identifier>
          </entity>
          <period>
            <instant>2024-09-28</instant>
          </period>
        </context>
        <unit id="u1">
          <measure>iso4217:USD</measure>
        </unit>
        <us-gaap:Revenues contextRef="c1" unitRef="u1" decimals="-6">391035000000</us-gaap:Revenues>
        <us-gaap:NetIncomeLoss contextRef="c1" unitRef="u1" decimals="-6">93736000000</us-gaap:NetIncomeLoss>
        <us-gaap:Assets contextRef="c2" unitRef="u1" decimals="-6">354998000000</us-gaap:Assets>
      </xbrl>
    XML
  end

  subject(:xbrl) { described_class.new(xml) }

  describe "#context_refs" do
    it "parses context elements" do
      refs = xbrl.context_refs
      expect(refs.length).to eq(2)
      expect(refs.first[:id]).to eq("c1")
      expect(refs.first[:entity]).to eq("0000320193")
      expect(refs.first[:start_date]).to eq("2023-09-30")
      expect(refs.first[:end_date]).to eq("2024-09-28")
    end

    it "parses instant contexts" do
      refs = xbrl.context_refs
      expect(refs.last[:instant]).to eq("2024-09-28")
    end
  end

  describe "#facts" do
    it "extracts fact elements including XBRL child elements" do
      facts = xbrl.facts
      expect(facts.length).to eq(11)
      expect(facts.first[:name]).to eq("xbrl")
      expect(facts.first[:namespace]).to eq("http://www.xbrl.org/2003/instance")
    end

    it "includes namespace metadata" do
      facts = xbrl.facts
      namespaces = facts.map { |f| f[:namespace] }.uniq
      expect(namespaces).to include("http://www.xbrl.org/2003/instance")
    end
  end

  describe "#units" do
    it "parses unit elements" do
      units = xbrl.units
      expect(units.length).to eq(1)
      expect(units.first[:id]).to eq("u1")
      expect(units.first[:measure]).to eq("iso4217:USD")
    end
  end

  describe "#financial_concepts" do
    it "returns us-gaap namespace concepts" do
      concepts = xbrl.financial_concepts
      expect(concepts.length).to eq(3)
      expect(concepts.first[:name]).to eq("Revenues")
    end

    it "returns empty array when no us-gaap namespace" do
      xml_no_gaap = <<~XML
        <xbrl xmlns="http://www.xbrl.org/2003/instance">
          <custom:Data contextRef="c1">value</custom:Data>
        </xbrl>
      XML
      x = described_class.new(xml_no_gaap)
      expect(x.financial_concepts).to eq([])
    end
  end

  describe "#to_s" do
    it "includes fact count" do
      expect(xbrl.to_s).to eq("#<XBRL facts=11>")
    end
  end

  describe "XML parsing errors" do
    it "falls back to non-strict parsing on invalid XML" do
      xml_broken = "<xbrl><unclosed>data"
      x = described_class.new(xml_broken)
      expect(x).to be_a(described_class)
    end
  end
end

RSpec.describe Edgar::XBRL::InlineXBRL do
  let(:html) do
    <<~HTML
      <html xmlns:us-gaap="http://fasb.org/us-gaap/2024">
        <head></head>
        <body>
          <context id="c1">
            <period><instant>2024-09-28</instant></period>
          </context>
          <us-gaap:Revenues name="us-gaap:Revenues" contextref="c1" unitref="u1" decimals="-6" format="numdotdecimal" scale="6">391035000000</us-gaap:Revenues>
          <us-gaap:NetIncomeLoss name="us-gaap:NetIncomeLoss" contextref="c1">93736000000</us-gaap:NetIncomeLoss>
          <div name="dei:EntityName" contextref="c1">Apple Inc.</div>
        </body>
      </html>
    HTML
  end

  subject(:ixbrl) { described_class.new(html) }

  describe "#facts" do
    it "extracts inline facts from elements with name and contextref" do
      facts = ixbrl.facts
      expect(facts.length).to eq(3)
      expect(facts.first[:name]).to eq("us-gaap:Revenues")
    end

    it "includes inline-specific attributes" do
      fact = ixbrl.facts.first
      expect(fact[:format]).to eq("numdotdecimal")
      expect(fact[:scale]).to eq("6")
    end
  end

  describe "#context_refs" do
    it "parses context elements from HTML" do
      refs = ixbrl.context_refs
      expect(refs.length).to eq(1)
      expect(refs.first[:instant]).to eq("2024-09-28")
    end
  end

  describe "#financial_concepts" do
    it "filters to us-gaap and dei concepts" do
      concepts = ixbrl.financial_concepts
      expect(concepts.length).to eq(3)
    end
  end
end
