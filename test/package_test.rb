# frozen_string_literal: true

require 'tmpdir'
require 'open3'
require 'bundler'
require_relative 'support/local_test'

# Run the gem with no checkout or development bundle on its load path.
class PackageTest < LocalTest
  def test_development_version
    assert_equal '0.0.0', Ecourier::VERSION
    assert_equal Ecourier::VERSION, Gem::Specification.load('ecourier.gemspec').version.to_s
  end

  def test_installed_gem
    reply
    run_installed(<<~RUBY)
      require 'ecourier'
      abort unless Gem.loaded_specs.fetch('ecourier').version.to_s == Ecourier::VERSION
      abort unless Ecourier::VERSION == ARGV.fetch(1)
      client = Ecourier::Client.new('local', base_url: ARGV.fetch(0))
      abort unless client.request('GET', '/check').code == '200'
    RUBY
    assert @server.requests.first.headers.fetch('user-agent').start_with?("ecourier-ruby-sdk/#{Ecourier::VERSION} ")
  end

  def test_invalid_escapes_with_rubys_default_json
    # Bundler's development dependencies can select a stricter JSON parser.
    reply(bytes: '{"id":"abc\q"}')
    run_installed(<<~'RUBY')
      require 'ecourier'
      client = Ecourier::Client.new('local', base_url: ARGV.fetch(0))
      begin
        client.documents.send_xml('xml', 'Peppol', 'GLN', '1', 'GLN', '2')
        abort 'Accepted an invalid receipt escape'
      rescue Ecourier::UnexpectedResponseError => error
        abort unless error.cause.is_a?(JSON::ParserError)
      end
      begin
        Ecourier::WebhookEventFactory.from_request_body('{"event":"New","event_id":"abc\uD800\u0041"}')
        abort 'Accepted an invalid surrogate pair'
      rescue ArgumentError
        exit 0
      end
    RUBY
  end

  private

  def run_installed(script)
    Dir.mktmpdir do |project|
      archive = File.join(project, 'ecourier.gem')
      home = File.join(project, 'gems')
      run_ruby({}, Dir.pwd, '-S', 'gem', 'build', 'ecourier.gemspec', '--output', archive)
      env = { 'GEM_HOME' => home, 'GEM_PATH' => home, 'RUBYLIB' => nil, 'RUBYOPT' => nil }
      run_ruby(env, project, '-S', 'gem', 'install', '--local', '--no-document', archive)
      run_ruby(env, project, '-e', script, @server.url, Ecourier::VERSION)
    end
  end

  def run_ruby(env, directory, *arguments)
    output, status = Bundler.with_unbundled_env do
      Open3.capture2e(env, Gem.ruby, *arguments, chdir: directory)
    end
    assert status.success?, output
  end
end
