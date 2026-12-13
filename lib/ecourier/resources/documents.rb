# frozen_string_literal: true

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
    # @return [Paginator] lazy sequence of DocumentListItemData
    def list(status: nil, channel: nil, company_id: nil, direction: nil, per_page: 25)
      Paginator.new(@transport, '/documents', DocumentListItemData, per_page, status:, channel:, company_id:,
                                                                              direction:)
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
    # @return [SendDocumentData] submission receipt
    def send_json(channel, document)
      raise ArgumentError, 'Missing channel' if channel.nil?
      raise ArgumentError, 'Missing document' if document.nil?

      payload = Payload.json({ 'channel' => channel, 'document' => document }, nil)
      Reader.new(@transport.call('POST', '/documents/json', **payload)).read(SendDocumentData)
    end

    # Submit XML for asynchronous validation. Check delivery through find or webhooks.
    # @param xml [String] raw bytes in the selected channel's schema
    # @param channel [String] destination network
    # @param sender_scheme [String] sender identifier scheme
    # @param sender_id [String] sender address within the scheme
    # @param recipient_scheme [String] recipient identifier scheme
    # @param recipient_id [String] recipient address within the scheme
    # @return [SendDocumentData] submission receipt
    def send_xml(xml, channel, sender_scheme, sender_id, recipient_scheme, recipient_id)
      raise ArgumentError, 'Invalid xml' unless xml.is_a?(String)

      headers = {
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
