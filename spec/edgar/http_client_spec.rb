RSpec.describe Edgar::HTTPClient do
  subject(:client) { described_class.new }

  let(:url) { "https://www.sec.gov/test.json" }

  describe "#get" do
    it "makes a GET request with User-Agent" do
      stub = stub_request(:get, url).to_return(status: 200, body: "{}",
                                               headers: { "Content-Type" => "application/json" })
      client.get(url)
      expect(stub).to have_been_requested
    end

    it "raises on 429" do
      stub_request(:get, url).to_return(status: 429)
      expect { client.get(url) }.to raise_error(Edgar::HTTPClient::RateLimitError)
    end

    it "raises on 525" do
      stub_request(:get, url).to_return(status: 525)
      expect { client.get(url) }.to raise_error(Edgar::HTTPClient::SslVerificationError)
    end

    it "raises on other errors" do
      stub_request(:get, url).to_return(status: 404)
      expect { client.get(url) }.to raise_error(RuntimeError, /HTTP 404/)
    end
  end

  describe "#post" do
    it "makes a POST request" do
      stub = stub_request(:post, url).with(body: "data").to_return(status: 200, body: "{}")
      client.post(url, body: "data")
      expect(stub).to have_been_requested
    end
  end

  describe "#download_text" do
    it "returns decompressed body" do
      stub_request(:get, url).to_return(status: 200, body: "hello world")
      expect(client.download_text(url)).to eq("hello world")
    end

    it "decompresses gzip body" do
      io = StringIO.new.tap(&:binmode)
      gz = Zlib::GzipWriter.new(io)
      gz.write("compressed data")
      gz.close
      stub_request(:get, url).to_return(status: 200, body: io.string, headers: { "Content-Encoding" => "gzip" })
      expect(client.download_text(url)).to eq("compressed data")
    end

    it "decompresses .gz URLs" do
      gz_url = "https://www.sec.gov/Archives/edgar/full-index/2024/QTR1/company.gz"
      io = StringIO.new.tap(&:binmode)
      gz = Zlib::GzipWriter.new(io)
      gz.write("index data")
      gz.close
      stub_request(:get, gz_url).to_return(status: 200, body: io.string)
      expect(client.download_text(gz_url)).to eq("index data")
    end

    it "returns body on decompression error" do
      bad_gzip = "#{[0x1f, 0x8b].pack('C*')}corrupted"
      stub_request(:get, url).to_return(status: 200, body: bad_gzip)
      expect(client.download_text(url)).to eq(bad_gzip)
    end
  end

  describe "#download_json" do
    it "parses JSON response" do
      stub_request(:get, url).to_return(status: 200, body: '{"key":"value"}',
                                        headers: { "Content-Type" => "application/json" })
      expect(client.download_json(url)).to eq("key" => "value")
    end
  end

  describe "rate limiting" do
    it "enforces min interval between requests" do
      stub_request(:get, url).to_return(status: 200, body: "{}")
      client.get(url)
      t1 = Process.clock_gettime(Process::CLOCK_MONOTONIC)
      client.get(url)
      t2 = Process.clock_gettime(Process::CLOCK_MONOTONIC)
      expect(t2 - t1).to be >= 0.1
    end
  end

  describe "retries" do
    it "retries on 5xx errors" do
      stub = stub_request(:get, url).to_return(
        { status: 502 }, { status: 502 }, { status: 200, body: "ok" }
      )
      response = client.get(url)
      expect(response.status).to eq(200)
      expect(stub).to have_been_requested.times(3)
    end

    it "retries on 429" do
      stub = stub_request(:get, url).to_return(
        { status: 429 }, { status: 429 }, { status: 200, body: "ok" }
      )
      response = client.get(url)
      expect(response.status).to eq(200)
      expect(stub).to have_been_requested.times(3)
    end

    it "raises after exhausting retries" do
      client_with_few_retries = described_class.new(rate_limit: 100, retries: 1)
      stub = stub_request(:get, url).to_return(status: 502)
      expect { client_with_few_retries.get(url) }.to raise_error(/HTTP 502/)
      expect(stub).to have_been_requested.at_least_times(2)
    end

    it "retries POST on 5xx using retry_if" do
      stub = stub_request(:post, url).to_return(
        { status: 502 }, { status: 200, body: "ok" }
      )
      response = client.post(url)
      expect(response.status).to eq(200)
      expect(stub).to have_been_requested.times(2)
    end
  end

  describe "custom headers" do
    it "merges additional headers" do
      stub = stub_request(:get, url).with(headers: { "X-Custom" => "value" }).to_return(status: 200, body: "{}")
      client.get(url, headers: { "X-Custom" => "value" })
      expect(stub).to have_been_requested
    end
  end
end
