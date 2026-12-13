# frozen_string_literal: true

require 'io/wait'
require_relative 'support/local_test'

# The client owns the connection for the duration of a download block.
class DownloadTest < LocalTest
  %i[content_as_xml render_as_html render_as_pdf].each do |method|
    define_method("test_#{method}_requires_block") do
      refused('block') { @client.documents.public_send(method, 'one') }
    end

    define_method("test_#{method}_returns_nil") do
      reply(bytes: "\xFF\x00".b)
      bytes = +''.b
      result = @client.documents.public_send(method, 'one') { |chunk| bytes << chunk }
      assert_nil result
      assert_equal "\xFF\x00".b, bytes
    end
  end

  def test_block_failure_closes_unread_stream
    closed = Queue.new
    @server.run do |socket, _|
      socket.write("HTTP/1.1 200 OK\r\nContent-Length: 10\r\n\r\npart")
      closed << (socket.wait_readable(2) && socket.eof?)
    end
    failure = IOError.new('destination full')
    error = assert_raises(IOError) do
      @client.documents.content_as_xml('one') { |chunk| raise failure unless chunk.empty? }
    end
    assert_same failure, error
    assert closed.pop(timeout: 3), 'the server still has an open stream'
  end

  def test_download_block_runs_on_callers_fiber
    reply(bytes: 'document')
    caller = Fiber.current
    @client.documents.content_as_xml('one') { |chunk| assert_same caller, Fiber.current unless chunk.empty? }
  end

  def test_early_break_closes_unread_stream
    closed = Queue.new
    @server.run do |socket, _|
      socket.write("HTTP/1.1 200 OK\r\nContent-Length: 10\r\n\r\npart")
      closed << (socket.wait_readable(2) && socket.eof?)
    end
    @client.documents.content_as_xml('one') { |chunk| break unless chunk.empty? }
    assert closed.pop(timeout: 3), 'the server still has an open stream'
  end

  def test_break_during_partial_chunk
    closed = stalled_chunk
    @client.documents.render_as_pdf('one') { |chunk| break unless chunk.empty? }
    assert closed.pop(timeout: 3), 'the server still has an open stream'
  end

  def test_local_error_during_partial_chunk
    closed = stalled_chunk
    failure = IOError.new('destination full')
    error = assert_raises(IOError) do
      @client.documents.content_as_xml('one') { |chunk| raise failure unless chunk.empty? }
    end
    assert_same failure, error
    assert closed.pop(timeout: 3), 'the server still has an open stream'
  end

  def test_complete_chunked_download
    @server.run do |socket, _|
      socket.write("HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\n\r\n3\r\nabc\r\n3\r\ndef\r\n0\r\n\r\n")
    end
    bytes = +''.b
    @client.documents.render_as_html('one') { |chunk| bytes << chunk }
    assert_equal 'abcdef', bytes
  end

  def test_overlapping_calls_release_surplus_connection
    peers = Queue.new
    @server.run do |socket, _|
      # Observe each connection after the server returns to its accept loop.
      peers << socket.dup
      Server.reply(socket, bytes: 'x', close: false)
    end
    caller = client(request_timeout: 2)
    caller.documents.content_as_xml('one') do |chunk|
      caller.companies.get('two') unless chunk.empty?
    end
    assert_equal 2, peers.size
    outer = peers.pop
    inner = peers.pop
    assert outer.wait_readable(2), 'the surplus session stayed open'
    assert_predicate outer, :eof?
    refute inner.wait_readable(0), 'the idle session was closed'
  ensure
    outer&.close
    inner&.close
    peers.pop.close until peers.empty?
  end

  private

  def stalled_chunk
    closed = Queue.new
    @server.run do |socket, _|
      # The caller should be able to leave before the remainder or the delimiter arrives.
      socket.write("HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\n\r\n1000\r\npart")
      closed << (socket.wait_readable(2) && socket.eof?)
    end
    closed
  end
end
