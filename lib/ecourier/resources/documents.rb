# frozen_string_literal: true

require 'time'

module Ecourier
  # Send, receive and inspect business documents.
  class DocumentsResource
    # @api private
    def initialize(transport)
      @transport = transport
    end

    # List sent and received documents, newest first. No request until used.
    # @param status [String, Array<String>] delivery states
    # @param channel [String, Array<String>] transmission networks
    # @param company_id [String, Array<String>] exact company IDs
    # @param direction [String, Array<String>] sent or received
    # @param per_page [Integer] 1 to 100 records per page
    # @param type [String, Array<String>] document types
    # @param ubl_id [String, Array<String>] exact business document numbers
    # @param ubl_uuid [String, Array<String>] exact business document UUIDs
    # @param created_from [Time] inclusive lower bound
    # @param created_to [Time] exclusive upper bound
    # @return [Paginator] lazy sequence of DocumentListItemData
    def list(status: nil, channel: nil, company_id: nil, direction: nil, per_page: 25,
             type: nil, ubl_id: nil, ubl_uuid: nil, created_from: nil, created_to: nil)
      Paginator.new(@transport, '/documents', DocumentListItemData, per_page,
                    status:, channel:, company_id:, direction:, type:, ubl_id:, ubl_uuid:,
                    created_from: timestamp(created_from), created_to: timestamp(created_to))
    end

    # Inspect delivery attempts and validation results.
    # @param document [String] document ID
    # @return [DocumentData] document details
    def find(document)
      Reader.new(get(document)).read(DocumentData)
    end

    # Get the HTTP response for find.
    # @param document [String] document ID
    # @return [Net::HTTPResponse] original document response
    def get(document)
      @transport.call('GET', path(document))
    end

    # Submit an invoice or credit note for conversion to the network's XML.
    # @param channel [String] destination network
    # @param document [InvoiceDocumentData] simplified invoice or credit note
    # @param idempotency_key [String] key for repeating the same submission
    # @param idempotency_key_ttl [Integer] lifetime of the key in seconds
    # @return [SendDocumentData] submission receipt
    def send_json(channel, document, idempotency_key: nil, idempotency_key_ttl: nil)
      raise ArgumentError, 'Missing channel' if channel.nil?
      raise ArgumentError, 'Missing document' if document.nil?

      payload = Payload.json({ 'channel' => channel, 'document' => document }, nil)
      payload.fetch(:headers).merge!(submission_headers(idempotency_key, idempotency_key_ttl))
      Reader.new(@transport.call('POST', '/documents/json', **payload)).read(SendDocumentData)
    end

    # Submit XML for asynchronous validation. Check delivery through find or webhooks.
    # @param xml [String] raw bytes in the selected channel's schema
    # @param channel [String] destination network
    # @param sender_scheme [String] sender identifier scheme
    # @param sender_id [String] sender address within the scheme
    # @param recipient_scheme [String] recipient identifier scheme
    # @param recipient_id [String] recipient address within the scheme
    # @param idempotency_key [String] key for repeating the same submission
    # @param idempotency_key_ttl [Integer] lifetime of the key in seconds
    # @return [SendDocumentData] submission receipt
    def send_xml(xml, channel, sender_scheme, sender_id, recipient_scheme, recipient_id,
                 idempotency_key: nil, idempotency_key_ttl: nil)
      raise ArgumentError, 'Invalid xml' unless xml.is_a?(String)

      headers = {
        **submission_headers(idempotency_key, idempotency_key_ttl),
        'Content-Type' => 'application/xml', 'Ecourier-Channel' => channel,
        'Ecourier-Sender-Scheme' => sender_scheme, 'Ecourier-Sender-Id' => sender_id,
        'Ecourier-Recipient-Scheme' => recipient_scheme, 'Ecourier-Recipient-Id' => recipient_id
      }
      Reader.new(@transport.call('POST', '/documents/xml', headers:, body: xml.b)).read(SendDocumentData)
    end

    # Download the XML. The SDK releases the stream even if the block raises.
    # @param document [String] document ID
    # @yield [String] each chunk of bytes
    # @raise [ArgumentError] before sending a request if the block is missing
    # @return [nil] on completion
    def content_as_xml(document, &)
      download(document, 'xml', nil, &)
    end

    # Download experimental HTML for invoices and credit notes except XRechnung Extension.
    # @param document [String] document ID
    # @param locale [String, nil] label language, English by default
    # @yield [String] each chunk of bytes, with automatic stream cleanup
    # @raise [ArgumentError] before sending a request if the block is missing
    # @return [nil] on completion
    def render_as_html(document, locale: nil, &)
      download(document, 'html', locale, &)
    end

    # Download an experimental PDF for invoices and credit notes except XRechnung Extension.
    # @param document [String] document ID
    # @param locale [String, nil] label language, English by default
    # @yield [String] each chunk of bytes, with automatic stream cleanup
    # @raise [ArgumentError] before sending a request if the block is missing
    # @return [nil] on completion
    def render_as_pdf(document, locale: nil, &)
      download(document, 'pdf', locale, &)
    end

    # Change an incoming document between Ready and Delivered.
    # @param document [String] received document ID
    # @param delivered [Boolean] true for Delivered, false for Ready
    # @return [DocumentData] updated document
    def mark_delivered(document, delivered: true)
      raise ArgumentError, 'Missing delivered' if delivered.nil?

      payload = Payload.json({ 'delivered' => delivered }, nil)
      Reader.new(@transport.call('PATCH', "#{path(document)}/delivered", **payload)).read(DocumentData)
    end

    private

    def timestamp(time)
      return unless time

      time.getutc.iso8601(9).sub(/\.?0+Z\z/, 'Z')
    end

    def submission_headers(key, ttl)
      raise ArgumentError, 'Invalid header Idempotency-Key' if key.is_a?(String) && key.b.match?(/\A[ \t]|[ \t]\z/)

      { 'Idempotency-Key' => key, 'Idempotency-Key-TTL' => ttl&.to_s }.compact
    end

    def path(document)
      "/documents/#{Parameters.segment(document, :document)}"
    end

    def download(document, format, locale, &block)
      raise ArgumentError, 'A download block is required' unless block

      query = { locale: } unless locale.nil?
      @transport.call('GET', "#{path(document)}/#{format}", query:, &block)
      nil
    end
  end
end
