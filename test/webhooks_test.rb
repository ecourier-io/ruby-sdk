# frozen_string_literal: true

require_relative 'support/local_test'

# Webhook properties beyond the wire format.
class WebhooksTest < Minitest::Test
  def test_constant_time_verification
    calls = []
    comparison = OpenSSL.method(:fixed_length_secure_compare)
    probe = lambda do |actual, expected|
      calls << [actual, expected]
      comparison.call(actual, expected)
    end
    signature = OpenSSL::HMAC.hexdigest('SHA256', 'secret', 'bytes')
    OpenSSL.stub(:fixed_length_secure_compare, probe) do
      assert Ecourier::WebhookSignature.verify('bytes', signature, 'secret')
    end
    assert_includes calls, [signature, signature]
  end

  def test_non_string_signature
    refute Ecourier::WebhookSignature.verify('body', ['unexpected'], 'secret')
  end

  def test_invalid_event_id_bytes
    body = %({"event":"Future.Change","event_id":"bad\xFF"}).b
    assert_raises(ArgumentError) { Ecourier::WebhookEventFactory.from_request_body(body) }
  end

  def test_unpaired_surrogate_in_unknown_payload
    body = '{"event":"Future.Change","event_id":"new","payload":{"items":["\udc00"]}}'
    assert_raises(ArgumentError) { Ecourier::WebhookEventFactory.from_request_body(body) }
  end

  def test_high_surrogate_followed_by_plain_code_point
    body = '{"event":"Future.Change","event_id":"abc\uD800\u0041"}'
    assert_raises(ArgumentError) { Ecourier::WebhookEventFactory.from_request_body(body) }
  end

  def test_valid_json_escapes
    body = <<~'JSON'
      {"event":"Future.Change","event_id":"\uD83d\uDE80","payload":["\\q","\\uD800","\"\/\b\f\n\r\t","\uD7FF\uE000"]}
    JSON
    event = Ecourier::WebhookEventFactory.from_request_body(body)
    assert_equal "\u{1F680}", event.event_id
    assert_equal ['\q', '\uD800', "\"/\b\f\n\r\t", "\uD7FF\uE000"], event.payload
  end

  def test_document_event_type
    event = older_event
    assert_instance_of Ecourier::DocumentWebhook, event
    assert_kind_of Ecourier::WebhookEvent, event
    assert_kind_of Data, event
  end

  def test_unknown_event_type
    event = Ecourier::WebhookEventFactory.from_request_body(
      '{"event":"Future.Change","event_id":"new","payload":{"items":[]}}'
    )
    assert_instance_of Ecourier::UnknownWebhook, event
    assert_kind_of Ecourier::WebhookEvent, event
    assert_kind_of Data, event
  end

  def test_older_event_list
    event = older_event
    assert_equal [], event.document.attempts
    assert_predicate event.document.attempts, :frozen?
  end

  def test_older_event_scalar
    event = older_event
    assert_nil event.occurred_at
    assert_nil event.document.created_at
    assert_nil event.document.sender
  end

  private

  def older_event
    Ecourier::WebhookEventFactory.from_request_body(
      '{"event":"Document.Receive.Ready","event_id":"old","payload":{"document":{}}}'
    )
  end
end
