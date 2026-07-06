RSpec.describe Edgar::Attachment do
  subject(:attachment) do
    described_class.new(
      sequence_number: 1,
      description: "Annual Report",
      document: "a10k.htm",
      document_type: "10-K",
      size: "10",
      url: "https://www.sec.gov/Archives/edgar/data/320193/000032019324000123/a10k.htm"
    )
  end

  describe "#display_description" do
    it "uses EXHIBIT_DESCRIPTIONS mapping" do
      att = described_class.new(sequence_number: 2, document_type: "EX-31")
      expect(att.display_description).to eq("Certification")
    end

    it "falls back to description" do
      expect(attachment.display_description).to eq("Annual Report")
    end
  end

  describe "#extension" do
    it "returns file extension" do
      expect(attachment.extension).to eq(".htm")
    end

    it "returns empty when no document" do
      att = described_class.new(sequence_number: 1)
      expect(att.extension).to eq("")
    end
  end

  describe "#is_text?" do
    it "true for .txt" do
      att = described_class.new(sequence_number: 1, document: "file.txt")
      expect(att.is_text?).to be true
    end

    it "true for TEXT type" do
      att = described_class.new(sequence_number: 1, document_type: "TEXT")
      expect(att.is_text?).to be true
    end

    it "false for html" do
      expect(attachment.is_text?).to be false
    end
  end

  describe "#is_xml?" do
    it "true for .xml" do
      att = described_class.new(sequence_number: 1, document: "data.xml")
      expect(att.is_xml?).to be true
    end

    it "true for .xsl" do
      att = described_class.new(sequence_number: 1, document: "style.xsl")
      expect(att.is_xml?).to be true
    end

    it "false for html" do
      expect(attachment.is_xml?).to be false
    end
  end

  describe "#is_html?" do
    it "true for .htm" do
      expect(attachment.is_html?).to be true
    end

    it "true for .html" do
      att = described_class.new(sequence_number: 1, document: "page.html")
      expect(att.is_html?).to be true
    end

    it "false for text" do
      att = described_class.new(sequence_number: 1, document: "file.txt")
      expect(att.is_html?).to be false
    end
  end

  describe "#is_binary?" do
    it "true for non-text/xml/html" do
      att = described_class.new(sequence_number: 1, document: "image.jpg")
      expect(att.is_binary?).to be true
    end

    it "false for text" do
      att = described_class.new(sequence_number: 1, document: "file.txt")
      expect(att.is_binary?).to be false
    end
  end

  describe "#empty?" do
    it "true when size is nil" do
      att = described_class.new(sequence_number: 1)
      expect(att.empty?).to be true
    end

    it "true when size is 0" do
      att = described_class.new(sequence_number: 1, size: "0")
      expect(att.empty?).to be true
    end

    it "false when size is present" do
      expect(attachment.empty?).to be false
    end
  end

  describe "#to_s" do
    it "includes sequence, type, description" do
      s = attachment.to_s
      expect(s).to include("seq=1")
      expect(s).to include("10-K")
    end
  end
end
