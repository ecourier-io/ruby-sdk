# frozen_string_literal: true

require_relative 'support/local_test'

# Missing required arguments must never make it to the wire.
class RequiredTest < LocalTest
  {
    company: ->(client) { client.companies.find(nil) },
    create_company: ->(client) { client.companies.create(nil) },
    data: ->(client) { client.companies.update('one', nil) },
    upload_data: ->(client) { client.companies.submit_authorisation_pdf('one', nil) },
    document: ->(client) { client.documents.get(nil) },
    invoice_document: ->(client) { client.documents.send_json('Peppol', nil) },
    channel: ->(client) { client.documents.send_json(nil, Ecourier::InvoiceLineData.new(id: 'a', name: 'b')) },
    delivered: ->(client) { client.documents.mark_delivered('one', delivered: nil) },
    participant: ->(client) { client.participants.find(nil) },
    create_participant: ->(client) { client.participants.create(nil) },
    participant_data: ->(client) { client.participants.update('one', nil) },
    lookup_channel: ->(client) { client.lookup.get(nil, 'GLN', '123') },
    scheme: ->(client) { client.lookup.get('Peppol', nil, '123') },
    participant_id: ->(client) { client.lookup.get('Peppol', 'GLN', nil) },
    method: ->(client) { client.request(nil, '/') },
    path: ->(client) { client.request('GET', nil) },
    per_page: ->(client) { client.companies.list(per_page: nil) },
    number: ->(client) { client.documents.list.page(nil) },
    body: ->(_client) { Ecourier::WebhookEventFactory.from_request_body(nil) }
  }.each do |name, call|
    define_method("test_nil_#{name}") do
      refused(name.to_s.end_with?('_data') ? 'data' : name.to_s.sub(/\A(create|lookup|invoice)_/, '')) do
        call.call(@client)
      end
    end
  end

  %w[xml channel sender_scheme sender_id recipient_scheme recipient_id].each_with_index do |name, index|
    define_method("test_nil_xml_#{name}") do
      args = %w[xml Peppol GLN sender GLN recipient]
      args[index] = nil
      refused(index.zero? ? 'xml' : 'header') { @client.documents.send_xml(*args) }
    end
  end
end
