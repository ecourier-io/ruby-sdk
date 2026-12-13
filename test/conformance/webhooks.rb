# frozen_string_literal: true

# Compare the parsed public event as well as the signature result.
module Webhooks
  private

  def webhook(data)
    known(data, nil, *%w[description event outside_spec webhook expect])
    input = data.fetch('webhook')
    known(input, 'webhook', *%w[body signature secret])
    expected = data.fetch('expect')
    known(expected, 'expect', 'verify', 'parse')
    body = file(input.fetch('body'))
    secret = input.fetch('secret')
    valid = Ecourier::WebhookSignature.verify(body, input.fetch('signature'), secret)
    check('expect.verify', valid == expected.fetch('verify'))
    parse(body, secret, expected['parse']) if expected['parse']
  rescue StandardError => error
    safe(error, secret)
    raise
  end

  def parse(body, secret, expected)
    known(expected, 'expect.parse', *%w[class event fields error])
    begin
      event = Ecourier::WebhookEventFactory.from_request_body(body)
    rescue StandardError => error
      safe(error, secret)
      check('expect.parse.error', expected['error'] == 'invalid_argument' && error.instance_of?(ArgumentError))
      return
    end
    check('expect.parse.error', !expected.key?('error'))
    check('expect.parse.class', event.class.name == "Ecourier::#{expected.fetch('class')}")
    key = snake(expected.fetch('event')).upcase
    cases = Ecourier::WebhookEventType
    check('expect.parse.event', cases.constants(false).include?(key) && event.event == cases.const_get(key))
    compare(expected.fetch('fields'), event, 'expect.parse.fields')
  end

  def webhook_member(event, name)
    return event.event_name if event.is_a?(Ecourier::UnknownWebhook) && name == 'event'
    return { 'document' => event.document } if event.is_a?(Ecourier::DocumentWebhook) && name == 'payload'

    event.public_send(snake(name)) if event.respond_to?(snake(name))
  end
end
