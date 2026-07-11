Gem::Specification.new do |spec|
  spec.name          = "ruby-edgar"
  spec.version       = "0.1.0"
  spec.authors       = ["Edgar Tools Ruby Port"]
  spec.summary       = "Ruby library to access SEC EDGAR filings"
  spec.description   = "A Ruby port of the edgartools Python library for accessing and analyzing SEC EDGAR filings, including company lookups, filing retrieval, and financial data extraction."
  spec.license       = "MIT"

  spec.required_ruby_version = ">= 3.0"

  spec.files = Dir["lib/**/*.rb"] + ["README.md"]
  spec.require_paths = ["lib"]

  spec.add_dependency "faraday", "~> 2.0"
  spec.add_dependency "faraday-retry", "~> 2.0"
  spec.add_dependency "nokogiri", "~> 1.15"
  spec.add_dependency "zeitwerk", "~> 2.6"

  spec.add_development_dependency "rspec", "~> 3.12"
  spec.add_development_dependency "vcr", "~> 6.0"
  spec.add_development_dependency "webmock", "~> 3.18"
end
