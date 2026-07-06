require "bundler/setup"
require "rspec/core/rake_task"

RSpec::Core::RakeTask.new(:test)

task :console do
  require "irb"
  require "bundler/setup"
  require "edgar"
  ARGV.clear
  IRB.start
end

task :build do
  sh "gem build edgar.gemspec"
end

task default: :test
