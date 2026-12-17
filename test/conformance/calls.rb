# frozen_string_literal: true

# Only the declared operations can be called from test data.
require_relative 'invoices'

module Calls
  include Invoices

  METHODS = {
    'lookupParticipant' => %i[lookup find_participant get],
    'participants.index' => %i[participants list],
    'participants.details' => %i[participants find get],
    'participants.create' => %i[participants create],
    'participants.update' => %i[participants update],
    'participants.delete' => %i[participants delete],
    'companies.index' => %i[companies list],
    'companies.details' => %i[companies find get],
    'companies.create' => %i[companies create],
    'companies.update' => %i[companies update],
    'companies.authorisation.pdf' => %i[companies submit_authorisation_pdf],
    'companies.delete' => %i[companies delete],
    'documents.index' => %i[documents list],
    'documents.details' => %i[documents find get],
    'documents.send-json' => %i[documents send_json],
    'documents.send-xml' => %i[documents send_xml],
    'documents.get-xml' => %i[documents content_as_xml],
    'documents.get-html' => %i[documents render_as_html],
    'documents.get-pdf' => %i[documents render_as_pdf],
    'documents.mark-delivered' => %i[documents mark_delivered]
  }.freeze

  private

  def validate(data)
    if data['request']
      known(data, nil, *%w[description outside_spec request exchanges expect])
      known(data['request'], 'request', *%w[method path query headers json body])
    else
      known(data, nil, *%w[description outside_spec operation call exchanges expect])
      check('operation', METHODS.key?(data['operation']))
      known(data.fetch('call'), 'call', *%w[args raw page take])
    end
    expected = data.fetch('expect')
    known(expected, 'expect', *%w[result items page response stream error])
    check('expect', expected.size <= 1)
    known(expected['stream'], 'expect.stream', 'file') if expected['stream']
    known(expected['page'], 'expect.page', *%w[items currentPage lastPage perPage total]) if expected['page']
    if expected['error']
      known(expected['error'], 'expect.error',
            *%w[type status message code fields response dataClass field retryAfter limit remaining resetsAt])
    end
    validate_exchanges(data)
  end

  def validate_exchanges(data)
    @exchanges = data.fetch('exchanges')
    @exchanges.each_with_index do |exchange, index|
      path = "exchanges[#{index}]"
      known(exchange, path, 'request', 'response')
      known(exchange.fetch('request'), "#{path}.request", *%w[method path query headers json body form])
      known(exchange.fetch('response'), "#{path}.response", *%w[status headers json body disconnect cut_off])
    end
  end

  def invoke(client, data)
    if data['request']
      args = data['request'].transform_keys(&:to_sym)
      args[:body] = file(args[:body]) if args[:body]
      return client.request(args.delete(:method), args.delete(:path), **args)
    end
    call = data.fetch('call')
    resource, name, raw = METHODS.fetch(data.fetch('operation'))
    method = client.public_send(resource).public_method(call['raw'] ? raw : name)
    result = execute(method, call, data.fetch('operation'))
    return result unless name == :list
    return result.page(call['page']) if call['page']

    call.key?('take') ? result.items.take(call['take']) : result.items.to_a
  end

  def validate_arguments(method, arguments)
    names = method.parameters.filter_map { |kind, key| key unless kind == :block }
    arguments.each_key { |key| check("call.args.#{key}", names.include?(snake(key))) }
  end

  def execute(method, call, operation)
    args = call.fetch('args').transform_keys { |key| snake(key) }
    validate_arguments(method, call.fetch('args'))
    build_models(operation, args)
    positional = method.parameters.filter_map { |kind, key| key if kind == :req }.map { |key| args.delete(key) }
    return method.call(*positional, **args) unless method.parameters.assoc(:block)

    bytes = +''.b
    method.call(*positional, **args) { |chunk| bytes << chunk }
    bytes
  end

  def build_models(operation, args)
    case operation
    when 'documents.index'
      %i[created_from created_to].each { |key| args[key] = Time.iso8601(args[key]) if args.key?(key) }
    when 'participants.create'
      args[:participant] = Ecourier::CreateParticipantData.new(**args[:participant].transform_keys(&:to_sym))
    when 'participants.update'
      args[:data] = Ecourier::UpdateParticipantData.new(**args[:data].transform_keys(&:to_sym))
    else
      build_submission(operation, args)
    end
  end

  def build_submission(operation, args)
    case operation
    when 'documents.send-json'
      args[:document] = invoice(:document, args[:document])
    when 'documents.send-xml'
      args[:xml] = file(args[:xml])
    when 'companies.create'
      args[:company] = company(Ecourier::CreateCompanyData, args[:company])
    when 'companies.update'
      args[:data] = Ecourier::UpdateCompanyData.new(**args[:data].transform_keys(&:to_sym))
    when 'companies.authorisation.pdf'
      args[:data] = company(Ecourier::SubmitAuthorisationPdfData, args[:data])
    end
  end

  def company(type, data)
    fields = data.transform_keys(&:to_sym)
    fields[:pdf] = file(fields[:pdf]) if fields[:pdf]
    if fields[:signer]
      fields[:signer] = Ecourier::CompanyAuthorisationSignerData.new(**fields[:signer].transform_keys(&:to_sym))
    end
    type.new(**fields)
  end

  def outcome(expected, result, error)
    return compare_error(expected['error'], error) if expected['error']

    path = ['expect', expected.keys.first].compact.join('.')
    check(path, !error, error&.class&.name)
    return if expected.empty?

    if expected['stream']
      check(path, result == file(expected['stream']))
    elsif expected['response']
      response(expected['response'], result, path)
    else
      compare(expected.values.first, result, path)
    end
  end
end
