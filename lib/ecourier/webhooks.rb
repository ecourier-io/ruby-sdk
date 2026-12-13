# frozen_string_literal: true

require 'openssl'

module Ecourier
  # Verify the original bytes before parsing or acting on a delivery.
  module WebhookSignature
    # @param body [String] unmodified request bytes
    # @param signature [String, nil] Signature header, nil if missing
    # @param secret [String] webhook signing key
    # @return [Boolean] whether the lower-case HMAC matches
    def self.verify(body, signature, secret)
      return false unless body.is_a?(String) && signature.is_a?(String) && secret.is_a?(String)
      return false if secret.empty? || signature.bytesize != 64

      digest = OpenSSL::HMAC.hexdigest('SHA256', secret, body)
      OpenSSL.fixed_length_secure_compare(digest, signature.b)
    end
  end

  # Known webhook names and a fallback for future types.
  module WebhookEventType
    # Outgoing submission recorded.
    DOCUMENT_SEND_CREATED = 'Document.Send.Created'
    # Outgoing delivery completed.
    DOCUMENT_SEND_DELIVERED = 'Document.Send.Delivered'
    # Outgoing delivery failed.
    DOCUMENT_SEND_FAILED = 'Document.Send.Failed'
    # Incoming document recorded.
    DOCUMENT_RECEIVE_CREATED = 'Document.Receive.Created'
    # Incoming document ready to collect.
    DOCUMENT_RECEIVE_READY = 'Document.Receive.Ready'
    # Recipient confirmed delivery.
    DOCUMENT_RECEIVE_DELIVERED = 'Document.Receive.Delivered'
    # See UnknownWebhook#event_name for the original value.
    UNKNOWN = 'Unknown'
  end

  # Shared envelope for every delivery. Deduplicate using event_id.
  # Both DocumentWebhook and UnknownWebhook match this module in a case expression.
  # @!attribute [r] event_id
  #   @return [String] stable delivery deduplication key.
  # @!attribute [r] event
  #   @return [String] WebhookEventType value.
  # @!attribute [r] occurred_at
  #   @return [Time, nil] instant the event was recorded.
  # @!attribute [r] version
  #   @return [Integer, nil] schema version.
  # @!attribute [r] team_id
  #   @return [String, nil] team owning this delivery.
  # @!attribute [r] mode
  #   @return [String, nil] live or test environment.
  # @!attribute [r] company_id
  #   @return [String, nil] associated company, absent after deletion or when unrelated.
  module WebhookEvent
  end

  # Document snapshot at the time of the event. Older events may lack fields, even required REST fields.
  # Missing lists are frozen empty arrays and other missing values are nil.
  # @!attribute [r] document
  #   @return [DocumentData] document as it was when the event occurred.
  DocumentWebhook = Data.define(:event_id, :event, :occurred_at, :version, :team_id, :mode, :company_id, :document) do
    include WebhookEvent
  end

  # Future event with its original payload intact.
  # @!attribute [r] event_name
  #   @return [String] event name as delivered.
  # @!attribute [r] payload
  #   @return [Object] recursively frozen JSON, including possible nil.
  UnknownWebhook = Data.define(
    :event_id, :event, :occurred_at, :version, :team_id, :mode, :company_id, :event_name, :payload
  ) do
    include WebhookEvent
  end

  # Parse a verified delivery and preserve unrecognised event types.
  module WebhookEventFactory
    # @param body [String] verified request bytes
    # @return [DocumentWebhook, UnknownWebhook] immutable event
    # @raise [ArgumentError] if the delivery cannot be decoded
    def self.from_request_body(body)
      raise ArgumentError, 'Invalid body' unless body.is_a?(String)

      Reader.new(nil).event(Reader.parse(body))
    rescue JSON::ParserError, UnexpectedResponseError
      raise ArgumentError, 'Invalid webhook body', cause: nil
    end
  end
end
