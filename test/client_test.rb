# frozen_string_literal: true

require_relative 'support/local_test'
require_relative 'support/invoice'

# Configuration and identity seen by an application or HTTP server.
class ClientTest < LocalTest
  include Invoice

  def test_user_agent
    reply
    @client.companies.delete('company')
    family = case RbConfig::CONFIG.fetch('host_os')
             when /linux/ then 'Linux'
             when /darwin/ then 'Darwin'
             when /mswin|mingw|cygwin/ then 'Windows'
             when /bsd/ then 'BSD'
             when /solaris|sunos/ then 'Solaris'
             else 'Unknown'
             end
    expected = "ecourier-ruby-sdk/#{Ecourier::VERSION} (Ruby #{RUBY_VERSION}; #{family}) " \
               "ruby-net-http/#{Net::HTTP::VERSION}"
    assert_equal expected, @server.requests.first.headers['user-agent']
  end

  def test_default_base_url
    transport = Ecourier::Client.new(KEY).instance_variable_get(:@transport)
    assert_equal 'https://api.ecourier.io/v1', transport.instance_variable_get(:@base).to_s
  end

  %w[localhost a.localhost 127.0.0.1 127.12.34.56 127.255.255.255 [::1]].each_with_index do |host, index|
    define_method("test_plain_loopback_#{index}") do
      assert Ecourier::Client.new(KEY, base_url: "http://#{host}")
    end
  end

  %w[localhost.example.com 127.0.0.1.example.com 127.0.0.0 example.com 128.0.0.1 [::2]
     127.1].each_with_index do |host, index|
    define_method("test_plain_remote_#{index}") do
      assert_raises(ArgumentError) { Ecourier::Client.new(KEY, base_url: "http://#{host}") }
    end
  end

  { connect_timeout: [:@connect, 10], request_timeout: [:@request, 100] }.each do |option, (member, seconds)|
    define_method("test_default_#{option}") do
      assert_equal seconds, @client.instance_variable_get(:@transport).instance_variable_get(member)
    end

    define_method("test_custom_#{option}") do
      configured = client(option => 0.125)
      assert_equal 0.125, configured.instance_variable_get(:@transport).instance_variable_get(member)
    end

    [0, -1, Float::INFINITY, -Float::INFINITY, Float::NAN, nil, 'slow'].each_with_index do |value, index|
      define_method("test_invalid_#{option}_#{index}") do
        assert_raises(ArgumentError) { client(option => value) }
      end
    end
  end

  ['', nil, 12, false].each_with_index do |key, index|
    define_method("test_invalid_key_#{index}") do
      assert_raises(ArgumentError) { Ecourier::Client.new(key) }
    end
  end

  %i[inspect to_s].each do |form|
    define_method("test_client_secret_#{form}") do
      refute_includes @client.public_send(form), KEY
    end
  end

  def test_secret_key_argument
    error = assert_raises(ArgumentError) { Ecourier::Client.new("#{KEY}\r") }
    refute_includes error.message, KEY
  end

  def test_secret_url_argument
    error = assert_raises(ArgumentError) { Ecourier::Client.new(KEY, base_url: "http://example.org/#{KEY}") }
    refute_includes error.message, KEY
  end

  def test_secret_path_argument
    error = refused('path') { @client.request('GET', "/#{KEY}/%2E%2e/..") }
    refute_includes error.message, KEY
  end

  %w[/a%2Fb/../../other /a%5cb/%2e./.%2E/other /a%2f..%2F../other /a%5C..%5c../other
     /a%2fb/..%5C../other].each_with_index do |path, index|
    define_method("test_ambiguous_path_#{index}") do
      refused('path') { @client.request('GET', path) }
    end
  end

  def test_encoded_identifier_and_query_are_preserved
    reply
    path = '/groups/a%2Fb/../c%5Cd?search=/../../other'
    _, warnings = capture_io { @client.request('GET', path) }
    refute_includes warnings, 'unescape is obsolete'
    assert_equal "/v1#{path}", @server.requests.first.target
  end

  def test_invalid_encoded_path
    refused('path') { @client.request('GET', '/a%FF') }
  end

  def test_secret_header_argument
    error = refused('header') { @client.request('GET', '/', headers: { 'X-Name' => "#{KEY}\0" }) }
    refute_includes error.message, KEY
  end

  def test_idempotency_key_whitespace
    reply(bytes: '{"id":"sent"}')
    quoted = '" job,7 "'
    send_json = ->(key) { @client.documents.send_json('Peppol', invoice, idempotency_key: key) }
    send_xml = ->(key) { @client.documents.send_xml('xml', 'Peppol', 'GLN', '1', 'GLN', '2', idempotency_key: key) }
    [send_json, send_xml].each do |submit|
      [' job', 'job ', "\tjob", "job\t"].each do |key|
        assert_raises(ArgumentError) { submit.call(key) }
      end
      submit.call(quoted)
    end
    keys = @server.requests.map { |request| request.headers['idempotency-key'] }
    assert_equal [quoted, quoted], keys
  end

  def test_invalid_idempotency_key
    error = refused('header') do
      @client.documents.send_xml('xml', 'Peppol', 'GLN', '1', 'GLN', '2', idempotency_key: "#{KEY}\n")
    end
    refute_includes error.message, KEY
  end

  def test_illegal_header_name
    refused('header') { @client.request('GET', '/', headers: { 'invalid name' => 'example' }) }
  end

  def test_host_from_base_url
    reply
    @client.request('GET', '/', headers: { 'hoSt' => 'another.example' })
    assert_equal @server.url.delete_prefix('http://').delete_suffix('/v1'), @server.requests.first.headers['host']
  end
end
