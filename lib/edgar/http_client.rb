# frozen_string_literal: true

require "faraday"
require "faraday/retry"
require "json"
require "zlib"
require "stringio"

module Edgar
  # Faraday-based HTTP client with rate limiting, retries, and gzip handling.
  class HTTPClient
    class RateLimitError < StandardError; end
    class SslVerificationError < StandardError; end

    attr_reader :last_request_time

    def initialize(
      rate_limit: Config::EDGAR_RATE_LIMIT_PER_SEC,
      timeout: Config::DEFAULT_TIMEOUT,
      connect_timeout: Config::DEFAULT_CONNECT_TIMEOUT,
      retries: 5
    )
      @rate_limit = rate_limit
      @min_interval = 1.0 / rate_limit
      @last_request_time = 0.0
      @mutex = Mutex.new
      @retries = retries

      @connection = build_connection(timeout, connect_timeout)
    end

    def get(url, **options)
      request(:get, url, **options)
    end

    def post(url, body: nil, **options)
      request(:post, url, body: body, **options)
    end

    def download_text(url)
      response = get(url)
      decompress_body(url, response.body, response.headers)
    end

    def download_json(url)
      response = get(url)
      body = decompress_body(url, response.body, response.headers)
      JSON.parse(body)
    end

    GZIP_MAGIC = [0x1f, 0x8b].freeze

    private

    def build_connection(timeout, connect_timeout)
      Faraday.new do |f|
        f.options[:timeout] = timeout
        f.options[:open_timeout] = connect_timeout

        f.request :retry, {
          max: @retries,
          interval: 1.0,
          interval_randomness: 0.5,
          backoff_factor: 2.0,
          retry_statuses: [429, 500, 502, 503, 504],
          retry_if: lambda { |env, _ex|
            env.response&.status == 429 || env.response&.status&.between?(500, 599)
          }
        }

        f.adapter Faraday.default_adapter
      end
    end

    def request(method, url, body: nil, **options)
      rate_limit!

      headers = {
        "User-Agent" => Config.user_agent,
        "Accept-Encoding" => "gzip, deflate"
      }
      headers.merge!(options[:headers]) if options[:headers]

      response = @connection.run_request(method, url, body, headers)

      raise RateLimitError, "429 Too Many Requests" if response.status == 429
      raise SslVerificationError, "SSL verification failed for #{url}" if response.status == 525

      raise "HTTP #{response.status} for #{url}" unless response.success?

      response
    end

    def decompress_body(url, body, headers)
      content_encoding = headers["content-encoding"].to_s.downcase
      is_gz_url = url.to_s.end_with?(".gz")
      is_gzip = content_encoding.include?("gzip") || is_gz_url

      if is_gzip || body.bytes.first(2) == GZIP_MAGIC
        Zlib::GzipReader.new(StringIO.new(body)).read
      else
        body
      end
    rescue Zlib::Error
      body
    end

    def rate_limit!
      @mutex.synchronize do
        elapsed = Process.clock_gettime(Process::CLOCK_MONOTONIC) - @last_request_time
        sleep(@min_interval - elapsed) if elapsed < @min_interval
        @last_request_time = Process.clock_gettime(Process::CLOCK_MONOTONIC)
      end
    end
  end
end
