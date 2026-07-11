# Run Tests

Run RSpec tests for the Edgar gem.

## Usage

```bash
# Run all tests (sequential with coverage)
bundle exec rspec

# Run in parallel (faster — 2 processes recommended)
bundle exec parallel_test spec/ -n 2 --type rspec

# Run in parallel with 4 processes
bundle exec parallel_test spec/ -n 4 --type rspec

# Run specific file
bundle exec rspec spec/edgar/company_spec.rb

# Run with VCR (record new cassettes)
VCR=all bundle exec rspec

# Run with coverage (sequential — parallel aggregates automatically)
COVERAGE=true bundle exec rspec
```

## Requirements
- `bundle install` first
- `EDGAR_IDENTITY` env var may be needed for integration tests
- VCR cassettes live in `spec/cassettes/`
- WebMock prevents real HTTP calls unless VCR cassette exists

## Parallel Execution

The `parallel_tests` gem is available for parallel execution. It runs each spec
file in a separate process. Coverage is aggregated automatically from all processes.

Timings on an M-series Mac:
| Mode       | Time  | Speedup |
| ---------- | ----- | ------- |
| Sequential | ~78s  | 1x      |
| 2 processes | ~49s | 1.6x    |
| 4 processes | ~43s | 1.8x    |

The bottleneck is `http_client_spec.rb` (~43s) which tests HTTP retry backoff
with real sleep delays. `aapl_integration_spec.rb` (~32s) is second, limited by
VCR cassette parsing.

## Before Committing

Always verify zero VCR errors before committing:

```bash
# Run full suite and check for "An HTTP request has been made that VCR does not know how to handle"
bundle exec rspec 2>&1 | grep -c "VCR does not know how to handle"
# Should output 0
```

VCR errors mean unstubbed HTTP requests are reaching VCR. Fix them by:
- Adding a WebMock `stub_request` for the URL in the test
- Adding the URL to the VCR cassette by re-recording
- Adding an `ignore_request` rule in `spec_helper.rb` if the URL is synthetic or out-of-scope
