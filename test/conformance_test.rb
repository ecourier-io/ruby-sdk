# frozen_string_literal: true

require 'minitest/autorun'
require 'yaml'
require 'open3'
require 'ecourier'
require_relative 'support/server'
require_relative 'conformance/comparison'
require_relative 'conformance/exchanges'
require_relative 'conformance/calls'
require_relative 'conformance/webhooks'

# Run the supplied HTTP examples and verify rejection of every negative control.
class ConformanceTest < Minitest::Test
  include Comparison
  include Exchanges
  include Calls
  include Webhooks

  RUNS = Hash.new(0)

  def self.pin(directory)
    commit = JSON.parse(File.read(ENV.fetch('CONFORMANCE_LOCK'))).fetch('commit')
    return warn 'Conformance checkout is unpinned' if commit.nil?

    ['rev-parse HEAD', 'status --porcelain'].zip([commit, '']).each do |command, expected|
      result, status = Open3.capture2('git', '-C', directory, *command.split)
      raise 'Conformance checkout differs from lock or is dirty' unless status.success? && result.chomp == expected
    end
  end

  def self.register(folder, cases = nil)
    paths = Dir.glob('**/*.yaml', base: File.join(ROOT, folder))
    raise "Missing #{folder}" if paths.empty?

    if cases
      missing = cases.keys - paths.map { |path| path.delete_suffix('.yaml') }
      raise "Missing controls: #{missing.join(', ')}" unless missing.empty?
    end
    paths.each do |path|
      name = path.delete_suffix('.yaml')
      define_method("test_#{folder}/#{name}") do
        RUNS[folder] += 1
        data = YAML.safe_load_file(File.join(ROOT, folder, path))
        next run_case(data) unless cases

        at = cases.fetch(name).fetch('at')
        failure = assert_raises(Minitest::Assertion) { run_case(data) }
        assert_equal at, failure.message.split(' | ').first, failure.message
      end
    end
  end

  if ENV.key?('CONFORMANCE_DIR')
    directory = ENV.fetch('CONFORMANCE_DIR')
    pin(directory)
    ROOT = File.join(directory, 'conformance')
    register('fixtures')
    register('must-fail', YAML.safe_load_file(File.join(ROOT, 'must-fail.yaml')).fetch('cases'))
    Minitest.after_run do
      puts "Conformance fixtures run: #{RUNS['fixtures']}, must-fail cases run: #{RUNS['must-fail']}"
    end
  else
    Minitest.after_run { puts 'Conformance fixtures were not run (CONFORMANCE_DIR is unset).' }

    def test_external_examples
      skip 'CONFORMANCE_DIR is unset. Conformance fixtures were not run.'
    end
  end

  private

  def run_case(data)
    return webhook(data) if data['webhook']

    validate(data)
    server = Server.new
    server.run { |socket, _request| answer(socket, server.requests.size - 1) }
    client = Ecourier::Client.new('test-api-key', base_url: server.url)
    begin
      result = invoke(client, data)
    rescue StandardError => error
      safe(error)
    ensure
      server.close
    end
    requests(server.requests)
    outcome(data.fetch('expect'), result, error)
  end
end
