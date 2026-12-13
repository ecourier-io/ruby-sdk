# frozen_string_literal: true

require 'net/http'
require 'ipaddr'
require 'timeout'
require_relative 'transport/status'

module Ecourier
  # A single idle connection can be shared without serialising concurrent calls.
  class Transport
    # Validate settings before constructing any resource.
    def initialize(api_key, base_url, connect_timeout, request_timeout)
      unless api_key.is_a?(String) && !api_key.empty? && !api_key.b.match?(/[\r\n\0]/)
        raise ArgumentError, 'Invalid api_key'
      end

      @key = api_key.dup.freeze
      @base = endpoint(base_url)
      @connect = timeout(connect_timeout, :connect_timeout)
      @request = timeout(request_timeout, :request_timeout)
      @lock = Mutex.new
      @idle = nil
    end

    # Keep nested resource inspections free of credentials.
    def inspect
      to_s
    end

    # Build the request before entering the network error boundary.
    def call(method, path, query: nil, headers: {}, body: nil, &)
      validate_headers(headers)
      target = @base.path + path
      target += "#{path.include?('?') ? '&' : '?'}#{URI.encode_www_form(query)}" if query && !query.empty?
      request = Net::HTTPGenericRequest.new(method, !body.nil?, method != 'HEAD', target, headers)
      request.body = body
      request['Authorization'] = "Bearer #{@key}"
      request['User-Agent'] = "ecourier-ruby-sdk/#{VERSION} (Ruby #{RUBY_VERSION}; #{system_name}) " \
                              "ruby-net-http/#{Net::HTTP::VERSION}"
      reply = exchange(request, &)
      raise Status.new(reply, @key).error unless reply.is_a?(Net::HTTPSuccess)

      reply
    end

    private

    def validate_headers(headers)
      headers.each do |name, value|
        raise ArgumentError, 'Invalid header name' unless name.is_a?(String) && name.b.match?(Parameters::TOKEN)
        raise ArgumentError, "Invalid header #{name}" unless value.is_a?(String) && !value.b.match?(/[\r\n\0]/)
      end
    end

    def endpoint(url)
      raise ArgumentError, 'Invalid base_url' unless url.is_a?(String)

      uri = URI.parse(url)
      valid = uri.is_a?(URI::HTTP) && uri.hostname && [uri.userinfo, uri.query, uri.fragment].none?
      raise ArgumentError, 'Invalid base_url' unless valid && (uri.scheme == 'https' || loopback?(uri.hostname))

      uri.path = uri.path.delete_suffix('/')
      uri
    rescue URI::Error
      raise ArgumentError, 'Invalid base_url', cause: nil
    end

    def loopback?(host)
      return true if host.downcase == 'localhost' || host.downcase.end_with?('.localhost') || host == '::1'

      host.start_with?('127.') && host != '127.0.0.0' && IPAddr.new(host).loopback? && !host.include?('/')
    rescue IPAddr::InvalidAddressError
      false
    end

    def timeout(value, name)
      return value if value.is_a?(Numeric) && value.real? && value.finite? && value.positive?

      raise ArgumentError, "Invalid #{name}"
    end

    def system_name
      case RUBY_PLATFORM
      when /linux/ then 'Linux'
      when /darwin/ then 'Darwin'
      when /mswin|mingw|cygwin/ then 'Windows'
      when /bsd/ then 'BSD'
      when /solaris|sunos/ then 'Solaris'
      else 'Unknown'
      end
    end

    def checkout
      @lock.synchronize do
        # A fork copies the descriptor and the mutex. Leave the parent's TLS session untouched.
        session = @idle if @idle_pid == Process.pid
        @idle = nil
        session
      end
    end

    def connection
      http = Net::HTTP.new(@base.hostname, @base.port)
      http.use_ssl = @base.scheme == 'https' # Only loopback endpoints may use cleartext.
      http.max_retries = 0 # A submission must never be replayed.
      http.ignore_eof = false # An incomplete body is a network failure at every status.
      http.open_timeout = [@connect, @request].min # Connecting is part of the total request deadline.
      # Bound each wait, including idle time between chunks in a download.
      http.read_timeout = @request
      http.write_timeout = @request
      http
    end

    def download(http, request)
      # Only successful headers end the deadline. Keep read_body on this fiber:
      # unwinding Net::HTTP mid-chunk can block while it reads the delimiter,
      # masking a caller's break or exception with a socket timeout.
      Fiber.new(blocking: Fiber.current.blocking?) do
        http.request(request) do |response|
          next unless response.is_a?(Net::HTTPSuccess)

          Fiber.yield(response)
          response.read_body { |chunk| Fiber.yield(chunk) }
        end
      end
    end

    def timed_request(http, request, transfer)
      # Socket timeouts alone restart on every read, including partial headers.
      Timeout.timeout(@request, Net::ReadTimeout) do
        http.start unless http.started?
        transfer ? transfer.resume : http.request(request)
      end
    end

    def stream_body(transfer)
      # Once the fiber returns, its result is the response itself.
      chunk = transfer.resume
      while transfer.alive?
        yield chunk
        chunk = transfer.resume
      end
    end

    def exchange(request, &block)
      http = checkout || connection
      transfer = download(http, request) if block
      reply = timed_request(http, request, transfer)
      if transfer&.alive?
        streaming = true
        stream_body(transfer, &block)
      end
      reusable = true
      reply
    rescue StandardError => error
      raise if streaming

      raise NetworkError, "HTTP request failed (#{error.class})"
    ensure
      release(http, reusable) if http
    end

    def release(http, reusable)
      @lock.synchronize do
        unless @idle || !reusable
          @idle_pid = Process.pid
          @idle = http
          return
        end
      end
      http.finish if http.started?
    end
  end
  private_constant :Transport
end
