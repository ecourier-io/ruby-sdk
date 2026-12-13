# frozen_string_literal: true

require_relative 'support/local_test'
require_relative 'support/invoice'

# Capture complete request bodies even when the API would reject business data.
class PayloadTest < LocalTest
  include Invoice

  SIGNER = { first_name: 'Chris', last_name: 'Frost', title: 'Manager' }.freeze
  COMPANY = {
    name: 'Ferry', country: 'DK', company_no: '12345678', signer: SIGNER, redirect_url: 'https://example.org/'
  }.freeze
  PARTICIPANT = {
    company_id: 'owner', scheme: 'GLN', identifier: '1234567890123', channels: ['Peppol'], capability_set_id: 'set'
  }.freeze
  TEXT = "A\u{1F680}\uFFFD"
  INVALID = "private\xED\xA0\x80"

  def test_all_create_company_fields
    assert_body(COMPANY) { @client.companies.create(company) }
  end

  def test_all_signer_fields
    assert_body(SIGNER, :signer) { @client.companies.create(company) }
  end

  def test_all_update_company_fields
    assert_body({ name: 'Port' }) { @client.companies.update('id', UpdateCompanyData.new(name: 'Port')) }
  end

  def test_all_pdf_fields
    actual = upload(signer)
    assert_equal({ 'pdf' => "\0\xFF".b, 'signer[first_name]' => 'Chris', 'signer[last_name]' => 'Frost',
                   'signer[title]' => 'Manager' }, actual)
  end

  def test_all_create_participant_fields
    assert_body(PARTICIPANT) { @client.participants.create(CreateParticipantData.new(**PARTICIPANT)) }
  end

  def test_all_update_participant_fields
    fields = PARTICIPANT.slice(:channels, :capability_set_id)
    assert_body(fields) { @client.participants.update('id', UpdateParticipantData.new(**fields)) }
  end

  {
    document: [], reference: [:invoice_document_references, 0], party: [:supplier],
    identifier: %i[customer participant], address: %i[supplier simplified_address], contact: %i[customer contact],
    line: [:lines, 0], tax: [:lines, 0, :tax_category], payment: [:payment], means: [:payment, :payment_means, 0],
    account: [:payment, :payment_means, 0, :account], totals: [:totals]
  }.each do |model, path|
    define_method("test_all_invoice_#{model}_fields") do
      expected = path.empty? ? DOCUMENT : DOCUMENT.dig(*path)
      assert_body(expected, :document, *path) { @client.documents.send_json('Peppol', invoice) }
    end
  end

  def test_json_unicode
    assert_body(TEXT, :signer, :first_name) do
      @client.companies.create(company.with(signer: signer.with(first_name: TEXT)))
    end
  end

  def test_form_unicode
    assert_equal TEXT.b, upload(signer.with(first_name: TEXT)).fetch('signer[first_name]')
  end

  def test_json_model_transcodes_text
    data = company.with(name: TEXT.encode('UTF-16LE'))
    assert_body(TEXT, :name) { @client.companies.create(data) }
  end

  def test_signer_transcodes_text
    person = signer.with(first_name: 'Søren'.encode('ISO-8859-1'))
    assert_equal 'Søren'.b, upload(person).fetch('signer[first_name]')
  end

  def test_raw_json_transcodes_keys_and_values
    data = { 'name'.encode('UTF-16LE') => 'Søren'.encode('ISO-8859-1'), 'bytes' => TEXT.b }
    assert_body({ name: 'Søren', bytes: TEXT }) { @client.request('POST', '/raw', json: data) }
  end

  def test_duplicate_key_after_transcoding
    fields = { 'private' => 'first', 'private'.encode('UTF-16LE') => 'second' }
    error = refused('key in json.items[0]') do
      @client.request('POST', '/raw', json: { 'items' => [fields] })
    end
    refute_includes error.message, 'private'
  end

  def test_excessive_json_nesting
    nested = 10_000.times.reduce('private') { |item, _| [item] }
    error = refused('json') { @client.request('POST', '/raw', json: nested) }
    refute_includes error.full_message, 'private'
    assert_nil error.cause
  end

  def test_raw_json_beyond_default_generator_limit
    nested = 150.times.reduce('leaf') { |item, _| [item] }
    reply
    @client.request('POST', '/raw', json: nested)
    assert_equal nested, JSON.parse(@server.requests.first.body, max_nesting: false)
  end

  def test_invalid_multibyte_text_has_safe_error
    text = "private\x00x".b.force_encoding('UTF-16LE')
    error = refused('company.name') { @client.companies.create(company.with(name: text)) }
    refute_includes error.full_message, 'private'
    assert_nil error.cause
  end

  def test_json_invalid_unicode
    data = company.with(signer: signer.with(first_name: INVALID))
    refused('company.signer.first_name') { @client.companies.create(data) }
  end

  def test_form_invalid_unicode
    data = SubmitAuthorisationPdfData.new(signer: signer.with(first_name: INVALID), pdf: 'bytes')
    refused('data.signer.first_name') { @client.companies.submit_authorisation_pdf('id', data) }
  end

  def test_raw_json_unicode
    assert_body({ text: TEXT }) { @client.request('POST', '/raw', json: { 'text' => TEXT }) }
  end

  { root: [INVALID, 'json'], nested: [{ 'children' => [INVALID] }, 'json.children[0]'],
    key: [{ 'children' => [{ INVALID => 'text' }] }, 'key in json.children[0]'] }.each do |name, (data, path)|
    define_method("test_raw_invalid_#{name}") do
      error = refused(path) { @client.request('POST', '/raw', json: data) }
      refute_includes error.message, 'private'
    end
  end

  def test_non_json_value
    refused('company.name') { @client.companies.create(company.with(name: Time.now)) }
  end

  def test_cyclic_array
    items = []
    items << items
    refused('json.items[0]') { @client.request('POST', '/raw', json: { 'items' => items }) }
  end

  def test_cyclic_hash
    data = {}
    data['parent'] = data
    refused('json.parent') { @client.request('POST', '/raw', json: data) }
  end

  def test_cyclic_model
    lines = []
    document = invoice.with(lines:)
    lines << document
    refused('document.lines[0]') { @client.documents.send_json('Peppol', document) }
  end

  def test_reused_container
    item = { 'id' => 1 }
    assert_body([{ id: 1 }, { id: 1 }]) { @client.request('POST', '/raw', json: [item, item]) }
  end

  { non_json: Date.new(2020, 4, 17), nan: Float::NAN, infinity: Float::INFINITY,
    application_record: Data.define(:private_note).new('sensitive'),
    response_record: Ecourier::SendDocumentData.new(id: 'sensitive') }.each do |name, value|
    define_method("test_quantity_path_#{name}") do
      data = invoice.with(lines: [line.with(quantity: value)])
      error = refused('document.lines[0].quantity') { @client.documents.send_json('Peppol', data) }
      refute_includes error.message, value.to_s
      refute_includes error.message, 'sensitive'
    end
  end

  private

  def signer
    CompanyAuthorisationSignerData.new(**SIGNER)
  end

  def company
    CreateCompanyData.new(**COMPANY, signer:)
  end

  def assert_body(expected, *path, &)
    reply(status: 400)
    assert_raises(BadRequestError, &)
    actual = JSON.parse(@server.requests.fetch(0).body, symbolize_names: true)
    assert_equal expected, path.empty? ? actual : actual.dig(*path)
  end

  def upload(person)
    reply(status: 400)
    data = SubmitAuthorisationPdfData.new(pdf: "\0\xFF".b, signer: person)
    assert_raises(BadRequestError) { @client.companies.submit_authorisation_pdf('owner', data) }
    request = @server.requests.first
    boundary = request.headers.fetch('content-type').split('boundary=').last
    request.body.split("--#{boundary}")[1...-1].to_h do |part|
      headers, content = part.split("\r\n\r\n", 2)
      [headers[/name="([^"]+)"/, 1], content.delete_suffix("\r\n")]
    end
  end
end
