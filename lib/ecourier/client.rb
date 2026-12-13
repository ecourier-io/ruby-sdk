# frozen_string_literal: true

module Ecourier
  # Thread-safe entry point for requests in one team's mode.
  # Reuses one idle session per client. Callers need no close step.
  class Client
    # @return [CompaniesResource] manage legal entities.
    attr_reader :companies

    # @return [DocumentsResource] submit and retrieve documents.
    attr_reader :documents

    # @return [ParticipantsResource] manage network registrations.
    attr_reader :participants

    # @return [LookupResource] inspect network capabilities.
    attr_reader :lookup

    # @param api_key [String] team key selecting test or live mode
    # @param base_url [String] full API root including the version
    # @param connect_timeout [Numeric] seconds allowed to connect
    # @param request_timeout [Numeric] seconds for a request or a stream's idle wait
    def initialize(api_key, base_url: 'https://api.ecourier.io/v1', connect_timeout: 10, request_timeout: 100)
      @transport = Transport.new(api_key, base_url, connect_timeout, request_timeout)
      @companies = CompaniesResource.new(@transport)
      @documents = DocumentsResource.new(@transport)
      @participants = ParticipantsResource.new(@transport)
      @lookup = LookupResource.new(@transport)
    end

    # Send an authenticated request under the configured API root.
    # @param method [String] HTTP token
    # @param path [String] endpoint path, optionally including a query
    # @param query [Hash{String => String, Array<String>}, nil] additional query values
    # @param headers [Hash{String => String}, nil] additional headers
    # @param json [Object] JSON value with string keys, nil for null, UNDEFINED to omit
    # @param body [String, nil] binary payload instead of JSON
    # @return [Net::HTTPResponse] original response
    def request(method, path, query: nil, headers: nil, json: UNDEFINED, body: nil)
      Parameters.request(method, path, query)
      payload = Payload.raw(headers, json, body)
      @transport.call(method, path.start_with?('/') ? path : "/#{path}", query:, **payload)
    end
  end
end
