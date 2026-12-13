# frozen_string_literal: true

module Ecourier
  # Maps completed error responses without consuming their original bodies.
  class Status
    ERRORS = {
      400 => BadRequestError, 401 => AuthenticationError, 402 => PaymentRequiredError, 403 => ForbiddenError,
      404 => NotFoundError, 410 => GoneError, 422 => ValidationError, 424 => FailedDependencyError,
      429 => RateLimitExceededError
    }.freeze

    # Hold the redaction key only for this response.
    def initialize(response, key)
      @response = response
      @key = key
    end

    # Build the exception for a non-success status.
    def error
      status = @response.code.to_i
      body = details
      message = clean(body['message']) || "Request failed with status #{status}."
      options = { response: @response, error_code: clean(body['code']) }
      options[:errors] = fields(body['errors']) if status == 422
      ERRORS.fetch(status, Error).new(message, **options)
    end

    private

    def details
      value = Reader.parse(@response.body.to_s)
      value.is_a?(Hash) ? value : {}
    rescue JSON::ParserError
      {}
    end

    def clean(value)
      value.gsub(@key, '[redacted]') if value.is_a?(String) && value.valid_encoding?
    end

    def fields(errors)
      return {} unless errors.is_a?(Hash)

      errors.each_with_object({}) do |(field, messages), result|
        next unless messages.is_a?(Array) && messages.all?(String)

        result[clean(field)] = messages.map { |message| clean(message) }
      end
    end
  end
  private_constant :Status
end
