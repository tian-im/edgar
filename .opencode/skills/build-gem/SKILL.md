# Build Gem

Build and verify the Edgar gem.

## Usage

```bash
# Build the gem
gem build ruby-edgar.gemspec

# Install locally
gem install ruby-edgar-0.1.0.gem

# Verify it loads
ruby -e 'require "edgar"; puts Edgar.version'
```

## Cleanup

```bash
rm -f ruby-edgar-*.gem
```
