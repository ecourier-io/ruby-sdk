# frozen_string_literal: true

require 'io/wait'
require_relative 'support/local_test'

# Both processes must have a request in flight before either gets its response.
class ForkTest < LocalTest
  if Process.respond_to?(:fork)
    def test_fork_uses_independent_connections
      caller = client(request_timeout: 4)
      parent = warm_connection(caller)
      pid = fork do
        parent.close
        exit!(caller.request('GET', '/child').body == '/v1/child')
      end
      assert_equal '/v1/parent', caller.request('GET', '/parent').body
    ensure
      parent&.close
      assert Process.wait2(pid).last.success?, 'child received the wrong reply' if pid
    end
  end

  private

  def warm_connection(caller)
    parent = nil
    @server.run do |socket, request|
      if request.target == '/v1/warm'
        # Retain this peer while the server accepts the child's new connection.
        parent = socket.dup
        Server.reply(socket, close: false)
      else
        raise 'parent connection was discarded' unless request.target == '/v1/child'
        raise 'missing parent request' unless parent.wait_readable(3)

        Server.reply(parent, bytes: @server.receive(parent).target)
        Server.reply(socket, bytes: request.target)
      end
    end
    caller.request('GET', '/warm')
    parent
  end
end
