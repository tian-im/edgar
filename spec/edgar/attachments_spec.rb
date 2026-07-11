RSpec.describe Edgar::Attachments do
  let(:html_att) do
    Edgar::Attachment.new(sequence_number: 1, document: "a10k.htm", purpose: "Report")
  end

  let(:xml_att) do
    Edgar::Attachment.new(sequence_number: 2, document: "aapl.xml", purpose: "XBRL")
  end

  let(:exhibit_att) do
    Edgar::Attachment.new(sequence_number: 3, document: "ex10.htm", purpose: "Exhibit")
  end

  let(:statement_att) do
    Edgar::Attachment.new(sequence_number: 4, document: "stmt.txt", purpose: "Statement")
  end

  subject(:attachments) { described_class.new([html_att, xml_att, exhibit_att, statement_att]) }

  describe "#each" do
    it "iterates over attachments" do
      names = attachments.map(&:document)
      expect(names).to eq(["a10k.htm", "aapl.xml", "ex10.htm", "stmt.txt"])
    end
  end

  describe "#[]" do
    it "accesses by index" do
      expect(attachments[0].document).to eq("a10k.htm")
    end
  end

  describe "#length" do
    it "returns count" do
      expect(attachments.length).to eq(4)
    end
  end

  describe "#exhibits" do
    it "returns attachments with exhibit purpose" do
      expect(attachments.exhibits.length).to eq(1)
      expect(attachments.exhibits.first.document).to eq("ex10.htm")
    end
  end

  describe "#reports" do
    it "returns attachments with report purpose" do
      expect(attachments.reports.length).to eq(1)
    end
  end

  describe "#statements" do
    it "returns attachments with statement purpose" do
      expect(attachments.statements.length).to eq(1)
    end
  end

  describe "#primary_documents" do
    it "returns attachments with lowest sequence" do
      expect(attachments.primary_documents.length).to eq(1)
      expect(attachments.primary_documents.first.sequence_number).to eq(1)
    end
  end

  describe "#primary_html_document" do
    it "returns first html document" do
      doc = attachments.primary_html_document
      expect(doc.document).to eq("a10k.htm")
    end

    it "returns nil when no html" do
      atts = described_class.new([xml_att])
      expect(atts.primary_html_document).to be_nil
    end
  end

  describe "#primary_xml_document" do
    it "returns first xml document" do
      doc = attachments.primary_xml_document
      expect(doc.document).to eq("aapl.xml")
    end
  end

  describe "#xbrl_document" do
    it "returns EX-101.INS document" do
      xbrl = Edgar::Attachment.new(sequence_number: 5, document_type: "EX-101.INS")
      atts = described_class.new([html_att, xbrl])
      expect(atts.xbrl_document.document_type).to eq("EX-101.INS")
    end

    it "returns ixbrl document" do
      ixbrl = Edgar::Attachment.new(sequence_number: 5, ixbrl: true, document_type: "EX-101.INS")
      atts = described_class.new([html_att, ixbrl])
      expect(atts.xbrl_document).not_to be_nil
    end

    it "returns nil when not found" do
      expect(attachments.xbrl_document).to be_nil
    end
  end

  describe "#datafiles" do
    it "returns xml attachments" do
      expect(attachments.datafiles.length).to eq(1)
    end
  end

  describe "#documents" do
    it "returns html and text attachments" do
      expect(attachments.documents.length).to eq(3)
    end
  end

  describe "#to_s" do
    it "includes count" do
      expect(attachments.to_s).to eq("#<Attachments count=4>")
    end
  end
end
