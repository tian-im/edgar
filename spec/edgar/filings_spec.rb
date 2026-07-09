# frozen_string_literal: true

RSpec.describe Edgar::Filings do
  let(:entries) do
    [
      build_filing(accession_number: "1", form: "10-K", filing_date: Date.new(2024, 9, 28)),
      build_filing(accession_number: "2", form: "10-Q", filing_date: Date.new(2024, 6, 29)),
      build_filing(accession_number: "3", form: "8-K", filing_date: Date.new(2024, 3, 15)),
      build_filing(accession_number: "4", form: "10-Q/A", filing_date: Date.new(2024, 7, 15))
    ]
  end

  subject(:filings) { described_class.new(entries) }

  describe "#initialize" do
    it "wraps Filing objects" do
      expect(filings.length).to eq(4)
    end

    it "converts hashes to Filing objects" do
      f = described_class.new([{ cik: 320_193, company: "Apple", form: "10-K", filing_date: "2024-09-28",
                                 accession_number: "1" }])
      expect(f.first).to be_a(Edgar::Filing)
    end

    it "converts IndexEntry objects to Filing objects" do
      entry = Edgar::FilingIndex::IndexEntry.new(cik: 320_193, company: "Apple", form: "10-K",
                                                 filing_date: "2024-09-28", accession_number: "1")
      f = described_class.new([entry])
      expect(f.first).to be_a(Edgar::Filing)
    end

    it "filters out nil entries" do
      f = described_class.new([nil])
      expect(f).to be_empty
    end
  end

  describe "#each" do
    it "iterates over entries" do
      forms = filings.map(&:form)
      expect(forms).to eq(%w[10-K 10-Q 8-K 10-Q/A])
    end
  end

  describe "#[]" do
    it "access by integer index" do
      expect(filings[0].form).to eq("10-K")
    end

    it "access by accession number" do
      expect(filings["2"].form).to eq("10-Q")
    end
  end

  describe "#empty?" do
    it "returns false when entries exist" do
      expect(filings.empty?).to be false
    end

    it "returns true when empty" do
      expect(described_class.new.empty?).to be true
    end
  end

  describe "#latest" do
    it "returns single Filing when n=1" do
      latest = filings.latest
      expect(latest).to be_a(Edgar::Filing)
      expect(latest.form).to eq("10-K")
    end

    it "returns n most recent as Filings when n>1" do
      latest = filings.latest(2)
      expect(latest).to be_a(Edgar::Filings)
      expect(latest.length).to eq(2)
      expect(latest.first.form).to eq("10-K")
      expect(latest[1].form).to eq("10-Q/A")
    end
  end

  describe "#head" do
    it "returns first n entries" do
      expect(filings.head(2).length).to eq(2)
      expect(filings.head(2).first.form).to eq("10-K")
    end
  end

  describe "#tail" do
    it "returns last n entries" do
      expect(filings.tail(2).length).to eq(2)
      expect(filings.tail(2).first.form).to eq("8-K")
    end
  end

  describe "#sample" do
    it "returns n random entries" do
      result = filings.sample(2)
      expect(result.length).to eq(2)
    end
  end

  describe "#filter" do
    it "filters by single form, including amendments by default" do
      result = filings.filter(form: "10-Q")
      # Matches both 10-Q and 10-Q/A (matching Python default behavior)
      expect(result.length).to eq(2)
    end

    it "filters by single form, excluding amendments" do
      result = filings.filter(form: "10-Q", amendments: false)
      expect(result.length).to eq(1)
      expect(result.first.form).to eq("10-Q")
    end

    it "filters by multi-form array, including amendments" do
      result = filings.filter(form: %w[10-K 10-Q])
      # 10-K matches 10-K (1), 10-Q matches 10-Q + 10-Q/A (2) = 3 total
      expect(result.length).to eq(3)
    end

    it "filters by multi-form array, excluding amendments" do
      result = filings.filter(form: %w[10-K 10-Q], amendments: false)
      expect(result.length).to eq(2)
    end

    it "filters by cik" do
      result = filings.filter(cik: 320_193)
      expect(result.length).to eq(4)
    end

    it "filters by filing_date" do
      result = filings.filter(filing_date: Date.new(2024, 6, 29))
      expect(result.length).to eq(1)
    end

    it "filters by date alias" do
      result = filings.filter(date: Date.new(2024, 6, 29))
      expect(result.length).to eq(1)
    end

    it "filters by date_start" do
      result = filings.filter(date_start: Date.new(2024, 6, 1))
      expect(result.length).to eq(3)
      result.each { |f| expect(f.filing_date).to be >= Date.new(2024, 6, 1) }
    end

    it "filters by date_end" do
      result = filings.filter(date_end: Date.new(2024, 7, 1))
      expect(result.length).to eq(2)
      result.each { |f| expect(f.filing_date).to be <= Date.new(2024, 7, 1) }
    end

    it "filters by date_start and date_end together" do
      result = filings.filter(date_start: Date.new(2024, 6, 1), date_end: Date.new(2024, 8, 1))
      expect(result.length).to eq(2)
    end

    it "filters by date_start as string" do
      result = filings.filter(date_start: "2024-06-01")
      expect(result.length).to eq(3)
    end

    it "filters by ticker matching company name" do
      result = filings.filter(ticker: "Apple")
      expect(result.length).to eq(4)
    end

    it "filters with amendments: false to exclude /A forms" do
      result = filings.filter(amendments: false)
      expect(result.length).to eq(3)
      result.each { |f| expect(f.form).not_to end_with("/A") }
    end

    it "filters by company_name" do
      result = filings.filter(company_name: "Apple")
      expect(result.length).to eq(4)
    end

    it "returns empty when no match" do
      result = filings.filter(form: "S-1")
      expect(result).to be_empty
    end

    it "filters by exchange" do
      stub_submissions
      result = filings.filter(exchange: "Nasdaq")
      expect(result.length).to eq(4)
    end

    it "filters by exchange with no matches" do
      stub_sec_json(Edgar::Config.submissions_url(320_193), {
                      "name" => "Test",
                      "tickers" => ["AAPL"],
                      "exchanges" => ["NYSE"],
                      "entityType" => "operating",
                      "filings" => { "recent" => { "form" => %w[10-K], "filingDate" => %w[2024-09-28], "accessionNumber" => %w[1] } }
                    })
      result = filings.filter(exchange: "LSE")
      expect(result.length).to eq(0)
    end
  end

  describe "#find_by_company" do
    it "filters by company name" do
      result = filings.find_by_company("Apple")
      expect(result.length).to eq(4)
    end
  end

  describe "#date_range" do
    it "returns min and max dates" do
      range = filings.date_range
      expect(range[:min]).to eq(Date.new(2024, 3, 15))
      expect(range[:max]).to eq(Date.new(2024, 9, 28))
    end

    it "returns nil for empty filings" do
      expect(described_class.new.date_range).to be_nil
    end
  end

  describe "#to_dict" do
    it "returns array of hashes" do
      expect(filings.to_dict).to be_an(Array)
      expect(filings.to_dict.first).to be_a(Hash)
    end
  end

  describe "#page" do
    it "returns first page by default" do
      page = filings.page(1, per_page: 2)
      expect(page.length).to eq(2)
      expect(page.first.form).to eq("10-K")
    end

    it "returns second page" do
      page = filings.page(2, per_page: 2)
      expect(page.length).to eq(2)
      expect(page.first.form).to eq("8-K")
    end

    it "returns empty page beyond total" do
      page = filings.page(10, per_page: 2)
      expect(page.length).to eq(0)
    end

    it "tracks current_page" do
      page = filings.page(2, per_page: 2)
      expect(page.current_page).to eq(2)
    end

    it "has default per_page" do
      expect(described_class.new.current_page).to eq(1)
    end
  end

  describe "#next_page" do
    it "returns next page" do
      page = filings.page(1, per_page: 2)
      next_p = page.next_page
      expect(next_p.first.form).to eq("8-K")
    end

    it "stays on last page when at end" do
      page = filings.page(2, per_page: 2)
      expect(page.next_page).to eq(page)
    end
  end

  describe "#previous_page" do
    it "returns previous page" do
      page = filings.page(2, per_page: 2)
      prev_p = page.previous_page
      expect(prev_p.first.form).to eq("10-K")
    end

    it "stays on first page when at start" do
      page = filings.page(1, per_page: 2)
      expect(page.previous_page).to eq(page)
    end
  end

  describe "#total_pages" do
    it "calculates total pages" do
      expect(filings.total_pages(per_page: 2)).to eq(2)
    end

    it "returns 0 for empty" do
      expect(described_class.new.total_pages).to eq(0)
    end
  end

  describe "#group_by_form" do
    it "groups filings by form type" do
      groups = filings.group_by_form
      expect(groups.keys).to contain_exactly("10-K", "10-Q", "8-K", "10-Q/A")
      expect(groups["10-K"].length).to eq(1)
    end
  end

  describe "#to_a" do
    it "returns array of filings" do
      expect(filings.to_a).to be_an(Array)
      expect(filings.to_a.length).to eq(4)
    end
  end

  describe "#to_hashes" do
    it "returns array of hashes" do
      hashes = filings.to_hashes
      expect(hashes.first).to be_a(Hash)
      expect(hashes.first[:form]).to eq("10-K")
    end
  end

  describe "#summary" do
    it "returns summary hash" do
      summary = filings.summary
      expect(summary[:count]).to eq(4)
      expect(summary[:date_range]).to eq("2024-03-15 - 2024-09-28")
      expect(summary[:form_counts]).to eq({ "10-K" => 1, "10-Q" => 1, "8-K" => 1, "10-Q/A" => 1 })
    end

    it "handles empty filings" do
      summary = described_class.new.summary
      expect(summary[:count]).to eq(0)
      expect(summary[:date_range]).to eq("N/A")
    end
  end

  describe ".from_quarter" do
    it "loads from filing index" do
      entries = [
        Edgar::FilingIndex::IndexEntry.new(cik: 320_193, company: "Apple", form: "10-K", filing_date: "2024-09-28",
                                           accession_number: "1")
      ]
      allow(Edgar::FilingIndex).to receive(:for).and_return(entries)
      result = described_class.from_quarter(2024, 4)
      expect(result.length).to eq(1)
      expect(result.first).to be_a(Edgar::Filing)
    end
  end

  describe ".from_years" do
    it "loads from multiple years and quarters" do
      entries = [
        Edgar::FilingIndex::IndexEntry.new(cik: 320_193, company: "Apple", form: "10-K", filing_date: "2024-09-28",
                                           accession_number: "1")
      ]
      allow(Edgar::FilingIndex).to receive(:for).and_return(entries)
      result = described_class.from_years([2024], quarters: [4])
      expect(result.length).to eq(1)
    end
  end
end
