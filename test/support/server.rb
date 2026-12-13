# frozen_string_literal: true

require 'socket'

# A loopback HTTP peer. Tests control the bytes sent, including partial replies.
class Server
  Request = Data.define(:verb, :target, :headers, :body)
  attr_reader :requests, :url

  def initialize
    @listener = TCPServer.new('127.0.0.1', 0)
    @url = "http://127.0.0.1:#{@listener.addr[1]}/v1"
    @requests = []
  end

  def run(&handler)
    @worker = Thread.new do
      while (socket = accept)
        serve(socket, &handler)
      end
    end
  end

  def close
    @listener.close
    @worker&.value
  end

  def receive(socket)
    method, target = socket.readline.split
    headers = {}
    until (line = socket.readline.chomp).empty?
      name, value = line.split(':', 2)
      headers[name.downcase] = [headers[name.downcase], value.strip].compact.join(', ')
    end
    request = Request.new(method, target, headers, socket.read(headers['content-length'].to_i))
    @requests << request
    request
  end

  def self.reply(socket, status: 200, headers: {}, bytes: '', cut: false, close: true)
    fields = { 'Content-Length' => bytes.bytesize, 'Connection' => close ? 'close' : 'keep-alive' }.merge(headers)
    socket.write("HTTP/1.1 #{status} Response\r\n")
    fields.each { |key, value| socket.write("#{key}: #{value}\r\n") }
    socket.write("\r\n", cut ? bytes.byteslice(0, bytes.bytesize / 2) : bytes)
  end

  private

  def accept
    @listener.accept
  rescue IOError
    raise unless @listener.closed?
  end

  def serve(socket)
    yield socket, receive(socket)
  ensure
    socket.close
  end
end
