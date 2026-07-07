# Run Tests

Run RSpec tests for the Edgar gem.

## Usage

```bash
# Run all tests
bundle exec rspec

# Run specific file
bundle exec rspec spec/edgar/company_spec.rb

# Run with VCR (record new cassettes)
VCR=all bundle exec rspec

# Run with coverage
COVERAGE=true bundle exec rspec
```

## Requirements
- `bundle install` first
- `EDGAR_IDENTITY` env var may be needed for integration tests
- VCR cassettes live in `spec/cassettes/`
- WebMock prevents real HTTP calls unless VCR cassette exists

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
