# frozen_string_literal: true

require_relative 'support/local_test'

# Construct errors without a server and exercise decoding failure boundaries.
class ErrorsTest < LocalTest
  API_ERRORS = [
    Ecourier::Error, Ecourier::BadRequestError, Ecourier::AuthenticationError, Ecourier::PaymentRequiredError,
    Ecourier::ForbiddenError, Ecourier::NotFoundError, Ecourier::GoneError, Ecourier::ValidationError,
    Ecourier::FailedDependencyError, Ecourier::RateLimitExceededError
  ].freeze

  API_ERRORS.each do |type|
    define_method("test_construct_#{type.name.split('::').last}") do
      response = Net::HTTPResponse.new('1.1', '400', 'Error')
      error = type.new('problem', response:, error_code: 'BadInput')
      assert_equal 'problem', error.message
      assert_equal 400, error.status
      assert_same response, error.response
      assert_equal 'BadInput', error.error_code
      assert_nil type.new('problem', response:).error_code
    end
  end

  def test_construct_validation_fields
    response = Net::HTTPResponse.new('1.1', '422', 'Invalid')
    fields = { 'id' => ['Required'] }
    assert_equal fields, Ecourier::ValidationError.new('invalid', response:, errors: fields).errors
    assert_empty Ecourier::ValidationError.new('invalid', response:).errors
  end

  def test_construct_rate_headers
    response = Net::HTTPResponse.new('1.1', '429', 'Busy')
    epoch = 10**30
    response['Retry-After'] = epoch.to_s
    response['X-RateLimit-Limit'] = (epoch + 2).to_s
    response['X-RateLimit-Remaining'] = '8'
    response['X-RateLimit-Reset'] = epoch.to_s
    error = Ecourier::RateLimitExceededError.new('busy', response:)
    assert_equal epoch, error.retry_after
    assert_equal epoch + 2, error.limit
    assert_equal 8, error.remaining
    assert_equal epoch, error.resets_at.to_i
    assert_equal epoch.to_s, error.response['x-ratelimit-reset']
  end

  def test_construct_network
    assert_equal 'offline', Ecourier::NetworkError.new('offline').message
  end

  def test_construct_unexpected
    response = Net::HTTPResponse.new('1.1', '200', 'OK')
    error = Ecourier::UnexpectedResponseError.new('unreadable', response:)
    assert_equal 'unreadable', error.message
    assert_same response, error.response
  end

  [Ecourier::MissingResponseFieldError, Ecourier::InvalidResponseFieldError].each do |type|
    define_method("test_construct_#{type.name.split('::').last}") do
      response = Net::HTTPResponse.new('1.1', '200', 'OK')
      error = type.new('Page', 'meta.total', response:)
      assert_equal 'Page', error.data_class
      assert_equal 'meta.total', error.field
      assert_same response, error.response
    end
  end

  { missing: '{}', non_object: '{"errors":["invalid"]}' }.each do |name, body|
    define_method("test_validation_fields_#{name}") do
      reply(status: 422, bytes: body)
      error = assert_raises(Ecourier::ValidationError) { @client.companies.get('one') }
      assert_equal({}, error.errors)
    end
  end

  def test_safe_parser_cause
    bytes = "{\n  \"amount\": PRIVATE_CUSTOMER_TEXT}"
    original = assert_raises(JSON::ParserError) { JSON.parse(bytes) }
    reply(bytes:)
    error = assert_raises(Ecourier::UnexpectedResponseError) { @client.companies.find('one') }
    assert_instance_of original.class, error.cause
    %i[line column byte_position].each do |field|
      assert_equal original.public_send(field), error.cause.public_send(field) if original.respond_to?(field)
    end
    refute_includes error.full_message, 'PRIVATE_CUSTOMER_TEXT'
    assert_instance_of String, error.response.body
    2.times { assert_equal bytes, error.response.body }
  end

  def test_invalid_receipt_text
    bytes = %({"id":"private\xFF"}).b
    reply(bytes:)
    error = assert_raises(Ecourier::UnexpectedResponseError) do
      @client.documents.send_xml('xml', 'Peppol', 'GLN', '1', 'GLN', '2')
    end
    assert_instance_of JSON::ParserError, error.cause
    refute_includes error.full_message, 'private'
    assert_equal bytes, error.response.body
  end

  def test_invalid_receipt_escape
    bytes = '{"id":"private\q"}'
    reply(bytes:)
    error = assert_raises(Ecourier::UnexpectedResponseError) do
      @client.documents.send_xml('xml', 'Peppol', 'GLN', '1', 'GLN', '2')
    end
    assert_instance_of JSON::ParserError, error.cause
    refute_includes error.full_message, 'private'
    assert_equal bytes, error.response.body
  end

  def test_invalid_error_message_escape
    reply(status: 400, bytes: '{"message":"bad\q"}')
    error = assert_raises(Ecourier::BadRequestError) { @client.companies.get('one') }
    assert_equal 'Request failed with status 400.', error.message
  end

  def test_invalid_validation_text
    bytes = %({"message":"invalid","errors":{"name":["bad\xFF"]}}).b
    reply(status: 422, bytes:)
    error = assert_raises(Ecourier::ValidationError) { @client.companies.get('one') }
    assert_equal 'Request failed with status 422.', error.message
    assert_empty error.errors
    assert_equal bytes, error.response.body
  end

  DEEP = (('[' * 160) + (']' * 160)).freeze

  def test_deep_success
    reply(bytes: %({"items":#{DEEP}}))
    assert_raises(Ecourier::UnexpectedResponseError) { @client.companies.find('one') }
  end

  def test_deep_webhook
    body = %({"event":"later","event_id":"id","payload":#{DEEP}})
    assert_raises(ArgumentError) { Ecourier::WebhookEventFactory.from_request_body(body) }
  end

  def test_deep_error
    reply(status: 403, bytes: %({"message":"private","extra":#{DEEP}}))
    error = assert_raises(Ecourier::ForbiddenError) { @client.companies.find('one') }
    assert_equal 'Request failed with status 403.', error.message
  end
end
