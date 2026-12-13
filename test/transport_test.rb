# frozen_string_literal: true

require 'io/wait'
require_relative 'support/local_test'

# Exercise transport failures before and after the status line.
class TransportTest < LocalTest
  def test_concurrent_requests
    @server.run { |socket, request| Server.reply(socket, bytes: request.target) }
    threads = Array.new(8) { |index| Thread.new { @client.request('GET', "/#{index}").body } }
    threads.each_with_index { |thread, index| assert_equal "/v1/#{index}", thread.value }
  end

  def test_connection_reuse
    connections = 0
    @server.run do |socket, _|
      connections += 1
      Server.reply(socket, close: false)
      while @server.requests.size < 5 && socket.wait_readable(0.5) && !socket.eof?
        @server.receive(socket)
        Server.reply(socket, close: false)
      end
    end
    5.times { @client.request('GET', '/health') }
    assert_equal 5, @server.requests.size
    assert_operator connections, :<, 5
  end

  def test_timeout_cause
    assert_instance_of Net::ReadTimeout, timed_out.cause
  end

  def test_stalled_error_body
    @server.run do |socket, _|
      socket.write("HTTP/1.1 404 Missing\r\nContent-Length: 8\r\n\r\npart")
      socket.wait_readable(3)
    end
    error = assert_raises(Ecourier::NetworkError) { client(request_timeout: 0.2).companies.find('id') }
    assert_instance_of Net::ReadTimeout, error.cause
  end

  def test_buffered_body_deadline
    assert_deadline("HTTP/1.1 200 OK\r\nContent-Length: 80\r\n\r\n", 'x') do |caller|
      caller.request('GET', '/')
    end
  end

  def test_partial_header_deadline
    assert_deadline("HTTP/1.1 200 OK\r\n", "X-Test: value\r\n") do |caller|
      caller.request('GET', '/')
    end
  end

  def test_download_header_deadline
    assert_deadline("HTTP/1.1 200 OK\r\n", "X-Test: value\r\n") do |caller|
      caller.documents.render_as_pdf('one') { flunk }
    end
  end

  def test_download_error_body_deadline
    assert_deadline("HTTP/1.1 404 Missing\r\nContent-Length: 80\r\n\r\n", 'x') do |caller|
      caller.documents.content_as_xml('one') { flunk }
    end
  end

  def test_timeout_message
    timeout = timed_out.message
    assert_match(/timeout/i, timeout)
    refute_equal refused_connection.message, timeout
  end

  def test_network_backtrace
    error = refused_connection
    assert_includes error.full_message, error.cause.class.name
    assert_includes error.full_message, error.backtrace.first
    assert_includes error.full_message, error.message
  end

  def test_non_http
    @server.run { |socket, _| socket.write("No status here\r\n\r\n") }
    error = assert_raises(Ecourier::NetworkError) { @client.companies.get('one') }
    assert_instance_of Net::HTTPBadResponse, error.cause
  end

  def test_oversized_header
    # Versions of net/http differ in whether they impose a field limit.
    large = 'A' * 1_048_576
    @server.run do |socket, _|
      Server.reply(socket, headers: { 'X-Large' => large })
    rescue Errno::EPIPE, Errno::ECONNRESET
      # A parser with a size limit may disconnect before the server finishes writing.
    end
    begin
      control = Net::HTTP.get_response(URI(@server.url))
    rescue Net::HTTPBadResponse => error
      failure = assert_raises(Ecourier::NetworkError) { @client.companies.get('one') }
      assert_instance_of error.class, failure.cause
    else
      assert_equal large, control['X-Large']
      assert_equal large, @client.companies.get('one')['X-Large']
    end
  end

  def test_stream_yields_before_completion
    gate = Queue.new
    @server.run do |socket, _|
      socket.write("HTTP/1.1 200 OK\r\nContent-Length: 6\r\n\r\nabc")
      raise 'stream buffered' unless gate.pop(timeout: 2)

      socket.write('def')
    end
    bytes = +''.b
    @client.documents.content_as_xml('id') do |chunk|
      bytes << chunk
      gate << true unless bytes.empty?
    end
    assert_equal 'abcdef', bytes
  end

  def test_stream_outlives_request_timeout
    @server.run do |socket, _|
      socket.write("HTTP/1.1 200 OK\r\nContent-Length: 24\r\n\r\n")
      24.times do
        sleep 0.02
        socket.write('a')
      end
    end
    bytes = +''.b
    client(request_timeout: 0.2).documents.render_as_pdf('one') { |chunk| bytes << chunk }
    assert_equal 'a' * 24, bytes
  end

  def test_stream_idle_timeout
    @server.run do |socket, _|
      socket.write("HTTP/1.1 200 OK\r\nContent-Length: 4\r\n\r\n")
      socket.wait_readable(3)
    end
    assert_raises(Net::ReadTimeout) { client(request_timeout: 0.2).documents.render_as_html('one') { flunk } }
  end

  private

  def assert_deadline(start, piece)
    progress = Queue.new
    @server.run do |socket, _|
      socket.write(start)
      80.times do
        break if socket.wait_readable(0.02)

        socket.write(piece)
        progress << true
      end
    rescue Errno::EPIPE, Errno::ECONNRESET
      # The deadline can close the connection between the wait and write.
    end
    started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    error = assert_raises(Ecourier::NetworkError) { yield client(request_timeout: 0.2) }
    elapsed = Process.clock_gettime(Process::CLOCK_MONOTONIC) - started
    assert_instance_of Net::ReadTimeout, error.cause
    assert_operator progress.size, :>=, 2
    assert_operator elapsed, :<, 1
  end

  def timed_out
    @server.run { |socket, _| socket.wait_readable(3) }
    assert_raises(Ecourier::NetworkError) { client(request_timeout: 0.2).request('GET', '/') }
  end

  def refused_connection
    endpoint = Server.new
    endpoint.close
    caller = Ecourier::Client.new(KEY, base_url: endpoint.url)
    assert_raises(Ecourier::NetworkError) { caller.request('GET', '/') }
  end
end
