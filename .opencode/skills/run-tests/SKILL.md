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
