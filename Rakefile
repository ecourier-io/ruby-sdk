# frozen_string_literal: true

require 'rake/testtask'
require 'rubocop/rake_task'

RuboCop::RakeTask.new(:lint) do |task|
  task.patterns = %w[Gemfile Rakefile ecourier.gemspec lib test]
end

Rake::TestTask.new do |task|
  task.libs << 'test'
  task.pattern = 'test/**/*_test.rb'
end

task default: %i[lint test]
