# frozen_string_literal: true

module Ecourier
  # Base for HTTP failures, including redirects.
  class Error < StandardError
    # @return [Integer] HTTP status received.
    attr_reader :status
    # @return [String, nil] machine-readable code supplied by the API.
    attr_reader :error_code
    # @return [Net::HTTPResponse] original response, including its body.
    attr_reader :response

    # @param message [String] explanation for the caller
    # @param response [Net::HTTPResponse] failed HTTP exchange
    # @param error_code [String, nil] optional API code
    def initialize(message, response:, error_code: nil)
      super(message)
      @response = response
      @status = response.code.to_i
      @error_code = error_code
    end
  end

  # The API could not process the request (400).
  class BadRequestError < Error; end

  # The API key was rejected (401).
  class AuthenticationError < Error; end

  # Billing prevented submission (402).
  class PaymentRequiredError < Error; end

  # The team cannot perform this action (403).
  class ForbiddenError < Error; end

  # The requested resource was not found (404).
  class NotFoundError < Error; end

  # The document content is no longer available (410).
  class GoneError < Error; end

  # The API rejected one or more fields (422).
  class ValidationError < Error
    # @return [Hash{String => Array<String>}] messages keyed by wire field name.
    attr_reader :errors

    # @param message [String] validation summary
    # @param response [Net::HTTPResponse] failed HTTP exchange
    # @param error_code [String, nil] optional API code
    # @param errors [Hash] individual field messages
    def initialize(message, response:, error_code: nil, errors: {})
      super(message, response:, error_code:)
      @errors = errors
    end
  end

  # A dependency of the lookup service failed (424).
  class FailedDependencyError < Error; end

  # The team exceeded its per-minute allowance (429).
  class RateLimitExceededError < Error
    # @return [Integer, nil] seconds to wait before trying again.
    attr_reader :retry_after
    # @return [Integer, nil] requests allowed each minute.
    attr_reader :limit
    # @return [Integer, nil] requests left this minute.
    attr_reader :remaining
    # @return [Time, nil] instant when the allowance resets.
    attr_reader :resets_at

    # @param message [String] reason for throttling
    # @param response [Net::HTTPResponse] response carrying the rate headers
    # @param error_code [String, nil] optional API code
    def initialize(message, response:, error_code: nil)
      super
      @retry_after = seconds_or_count('Retry-After')
      @limit = seconds_or_count('X-RateLimit-Limit')
      @remaining = seconds_or_count('X-RateLimit-Remaining')
      epoch = seconds_or_count('X-RateLimit-Reset')
      @resets_at = Time.at(epoch).utc if epoch
    end

    private

    def seconds_or_count(header)
      value = response[header]
      value.to_i if value&.b&.match?(/\A[0-9]+\z/)
    end
  end

  # A successful reply could not be decoded.
  class UnexpectedResponseError < StandardError
    # @return [Net::HTTPResponse] successful reply with the original bytes.
    attr_reader :response

    # @param message [String] reason decoding failed
    # @param response [Net::HTTPResponse] reply that could not be read
    def initialize(message, response:)
      super(message)
      @response = response
    end
  end

  # A required property was absent or null.
  class MissingResponseFieldError < UnexpectedResponseError
    # @return [String] nearest enclosing model name.
    attr_reader :data_class
    # @return [String] missing wire field.
    attr_reader :field

    # @param data_class [String] enclosing type
    # @param field [String] missing wire field
    # @param response [Net::HTTPResponse] incomplete reply
    def initialize(data_class, field, response:)
      super("Missing #{data_class}.#{field}", response:)
      @data_class = data_class
      @field = field
    end
  end

  # A property could not be read as its declared type.
  class InvalidResponseFieldError < UnexpectedResponseError
    # @return [String] nearest enclosing model name.
    attr_reader :data_class
    # @return [String] invalid wire field.
    attr_reader :field

    # @param data_class [String] enclosing type
    # @param field [String] invalid wire field
    # @param response [Net::HTTPResponse] reply containing the field
    def initialize(data_class, field, response:)
      super("Invalid #{data_class}.#{field}", response:)
      @data_class = data_class
      @field = field
    end
  end

  # Transport failure. The underlying exception is available through cause.
  class NetworkError < StandardError; end
end
