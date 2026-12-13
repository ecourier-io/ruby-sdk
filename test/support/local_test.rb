# frozen_string_literal: true

require 'ecourier'
require 'minitest/autorun'
require_relative 'server'

# Each client has an isolated loopback endpoint, including tests expecting no traffic.
class LocalTest < Minitest::Test
  KEY = 'credential-for-local-tests'

  def setup
    @server = Server.new
    @client = client
  end

  def teardown
    @server.close
  end

  private

  def client(**)
    Ecourier::Client.new(KEY, base_url: @server.url, **)
  end

  def reply(status: 200, bytes: '', headers: {})
    @server.run { |socket, _| Server.reply(socket, status:, bytes:, headers:) }
  end

  def refused(path, &)
    reply(status: 500)
    error = assert_raises(ArgumentError, &)
    assert_includes error.message, path
    assert_empty @server.requests
    error
  end
end
