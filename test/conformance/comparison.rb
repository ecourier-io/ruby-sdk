# frozen_string_literal: true

# Report failures in wire names even when the SDK exposes Ruby readers.
module Comparison
  STAMP = /\A(?!0000)\d{4}-\d\d-\d\dT(?:[01]\d|2[0-3]):[0-5]\d:[0-5]\d
          (?:\.\d{1,9})?(?:Z|[+-](?:[01]\d|2[0-3]):[0-5]\d)\z/x
  ERRORS = {
    Ecourier::Error => 'api', Ecourier::BadRequestError => 'bad_request',
    Ecourier::AuthenticationError => 'authentication', Ecourier::PaymentRequiredError => 'payment_required',
    Ecourier::ForbiddenError => 'forbidden', Ecourier::NotFoundError => 'not_found', Ecourier::GoneError => 'gone',
    Ecourier::ValidationError => 'validation', Ecourier::FailedDependencyError => 'failed_dependency',
    Ecourier::RateLimitExceededError => 'rate_limit_exceeded',
    Ecourier::UnexpectedResponseError => 'unexpected_response',
    Ecourier::MissingResponseFieldError => 'missing_response_field',
    Ecourier::InvalidResponseFieldError => 'invalid_response_field', Ecourier::NetworkError => 'network',
    ArgumentError => 'invalid_argument'
  }.freeze

  private

  def check(path, condition, detail = nil)
    assert condition, "#{path} | #{detail || 'mismatch'}"
  end

  def known(object, path, *allowed)
    (object.keys - allowed).each { |name| check([path, name].compact.join('.'), false, 'unknown field') }
  end

  def snake(name)
    name.gsub(/([a-z0-9])([A-Z])/, '\1_\2').downcase.to_sym
  end

  def member(object, name)
    return object[name] if object.is_a?(Hash)
    return webhook_member(object, name) if object.is_a?(Ecourier::WebhookEvent)

    reader = snake(name)
    object.public_send(reader) if object.respond_to?(reader) && object.public_method(reader).arity.zero?
  end

  def compare(expected, actual, path)
    case expected
    when Hash
      check(path, actual.is_a?(Data) || actual.is_a?(Hash))
      expected.each { |key, value| compare(value, member(actual, key), "#{path}.#{key}") }
    when Array
      check(path, actual.is_a?(Array) && actual.size == expected.size)
      expected.each_with_index { |value, index| compare(value, actual[index], "#{path}[#{index}]") }
    else
      check(path, comparable(expected) == comparable(actual), "expected #{expected.inspect}, got #{actual.inspect}")
    end
  end

  def comparable(value)
    return [:instant, (value.to_r * 1000).floor] if value.is_a?(Time)
    return value.iso8601 if value.is_a?(Date)
    return value unless value.is_a?(String) && value.match?(STAMP)

    Date.iso8601(value[0, 10], Date::GREGORIAN)
    comparable(Time.iso8601(value))
  rescue ArgumentError
    value
  end

  def response(expected, actual, path)
    known(expected, path, 'status', 'json')
    check(path, actual.is_a?(Net::HTTPResponse))
    compare(expected.fetch('status'), actual.code.to_i, "#{path}.status")
    compare(expected.fetch('json'), JSON.parse(actual.body.to_s), "#{path}.json")
  rescue JSON::ParserError
    check("#{path}.json", false, 'unreadable response')
  end

  def safe(error, secret = nil)
    ['test-api-key', secret].compact.reject(&:empty?).each do |key|
      [error.message, error.to_s, error.inspect].each do |form|
        check('secret', !form.include?(key), 'credential in exception')
      end
    end
  end

  def compare_error(expected, error)
    check('expect.error', error, 'call succeeded')
    check('expect.error.type', ERRORS[error.class] == expected.fetch('type'), error.class.name)
    expected.except('type').each do |key, value|
      path = "expect.error.#{key}"
      reader = { 'code' => :error_code, 'fields' => :errors }.fetch(key, snake(key))
      check(path, error.respond_to?(reader))
      actual = error.public_send(reader)
      case key
      when 'response' then response(value, actual, path)
      when 'fields' then validation_fields(value, actual, path)
      else compare(value, actual, path)
      end
    end
  end

  def validation_fields(expected, actual, path)
    check(path, actual.is_a?(Hash))
    expected.each do |name, messages|
      field = "#{path}.#{name}"
      # Malformed validation fields must be absent, even for callers using Hash#key?.
      messages.nil? ? check(field, !actual.key?(name)) : compare(messages, actual[name], field)
    end
  end
end
