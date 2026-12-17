# frozen_string_literal: true

require 'date'
require 'json'
require 'time'

module Ecourier
  # The schema names only exceptions to the default required string field.
  class Reader
    LOOKUP_FIELDS = {
      entity_name: 'entityName', registration_date: 'registrationDate', org_no: 'orgNo',
      registry_url: 'registryUrl',
      geo_info: 'geoInfo', additional_info: 'additionalInfo', document_types: 'documentTypes',
      phone_number: 'phoneNumber'
    }.freeze
    TYPES = {
      ParticipantLookupData => {
        websites: [String], contacts: [ParticipantLookupContactData],
        document_types: [ParticipantLookupDocumentTypeData]
      },
      ParticipantLookupDocumentTypeData => { profiles: [ParticipantLookupProfileData] },
      ParticipantLookupProfileData => { supported: :boolean },
      ParticipantData => {
        company: ParticipantCompanyData, capability_set: ParticipantCapabilitySetData,
        channels: [String], created_at: Time, updated_at: Time
      },
      CompanyData => {
        created_at: Time, updated_at: Time, authorisation: CompanyAuthorisationData,
        participants: [CompanyParticipantData]
      },
      CompanyAuthorisationData => { signed: :boolean, signer: CompanyAuthorisationSignerData },
      CompanyParticipantData => { channels: [String] },
      DocumentData => {
        sender: DocumentParticipantData, recipient: DocumentParticipantData, company: DocumentCompanyData,
        created_at: Time, transmitted_at: Time, ubl: DocumentUblData, validation: DocumentValidationData,
        attempts: [DocumentAttemptData]
      },
      DocumentListItemData => { created_at: Time, company: DocumentCompanyData, ubl: DocumentListUblData },
      DocumentAttemptData => { created_at: Time },
      DocumentValidationData => { errors: [DocumentValidationIssueData], warnings: [DocumentValidationIssueData] }
    }.freeze
    OPTIONAL = {
      ParticipantLookupData => %i[entity_name country registration_date org_no geo_info additional_info],
      ParticipantLookupContactData => ParticipantLookupContactData.members,
      ParticipantLookupDocumentTypeData => %i[name],
      ParticipantLookupProfileData => %i[name],
      ParticipantData => %i[capability_set],
      CompanyData => %i[authorisation],
      CompanyAuthorisationData => %i[sign_url redirect_url],
      DocumentData => %i[latest_e2e_message_uuid latest_e2e_transmission_id company transmitted_at],
      DocumentListItemData => %i[company],
      DocumentAttemptData => %i[error_message e2e_transmission_id],
      DocumentListUblData => DocumentListUblData.members,
      DocumentUblData => DocumentUblData.members,
      DocumentValidationIssueData => %i[code location]
    }.freeze
    STAMP = /\A(?!0000)\d{4}-\d\d-\d\dT
            (?:[01]\d|2[0-3]):[0-5]\d:[0-5]\d(?:\.\d{1,9})?(?:Z|[+-](?:[01]\d|2[0-3]):[0-5]\d)\z/x

    # Match a complete escape, including both halves of a surrogate pair.
    # A backslash left on its own marks an invalid escape.
    ESCAPE = %r{
      \\(?:
        ["\\/bfnrt]
        | u(?![dD][89a-fA-F])\h{4}
        | u[dD][89aAbB]\h{2}\\u[dD][c-fC-F]\h{2}
      )?
    }x

    # Validate a copy so a caller can still read the original response bytes.
    def self.parse(body)
      text = body.dup.force_encoding(Encoding::UTF_8)
      raise JSON::ParserError, 'Invalid UTF-8' unless text.valid_encoding?

      value = JSON.parse(text, freeze: true)
      # Older parsers silently rewrite bad escapes. Check the original spelling
      # after parsing so stricter versions still supply their error location.
      text.scan(ESCAPE) do |escape|
        raise JSON::ParserError, 'Invalid JSON escape' if escape == '\\'
      end

      value
    end

    # Bind errors to the exact response being decoded.
    def initialize(response)
      @response = response
    end

    # Decode one resource.
    def read(type)
      model(type, object)
    end

    # Read only the metadata needed to continue iterating.
    def items(type)
      records, meta = collection(type)
      [records, field(meta['last_page'], Integer, 'Page', 'meta.last_page')]
    end

    # Read all four counters when the caller asks for a page.
    def page(type)
      records, meta = collection(type)
      counts = %w[current_page last_page per_page total].to_h do |name|
        [name.to_sym, field(meta[name], Integer, 'Page', "meta.#{name}")]
      end
      Page.new(items: records, **counts)
    end

    # Require the immutable envelope keys even for historical events.
    def event(source)
      raise ArgumentError, 'Invalid body' unless source.is_a?(Hash)

      name = source['event']
      raise ArgumentError, 'Missing event or event_id' unless name.is_a?(String) && source['event_id'].is_a?(String)

      values = envelope(source)
      if document_event?(name)
        document = source['payload']
        raise ArgumentError, 'Missing document' unless document.is_a?(Hash) && document['document'].is_a?(Hash)

        DocumentWebhook.new(**values, event: name, document: model(DocumentData, document['document']))
      else
        UnknownWebhook.new(**values, event: WebhookEventType::UNKNOWN, event_name: name, payload: source['payload'])
      end
    end

    private

    def document_event?(name)
      WebhookEventType.constants(false).any? { |key| key != :UNKNOWN && WebhookEventType.const_get(key) == name }
    end

    def envelope(source)
      kinds = { event_id: String, occurred_at: Time, version: Integer, team_id: String, mode: String,
                company_id: String }
      kinds.to_h { |name, kind| [name, field(source[name.to_s], kind, 'WebhookEvent', name.to_s)] }
    end

    def collection(type)
      source = object
      [field(source['data'], [type], 'Page', 'data'), field(source['meta'], Hash, 'Page', 'meta')]
    end

    def object
      value = self.class.parse(@response.body.to_s)
      return value if value.is_a?(Hash)

      raise UnexpectedResponseError.new('Expected a JSON object', response: @response)
    rescue JSON::ParserError => error
      # Parser diagnostics may include a fragment of the customer's document.
      if error.respond_to?(:line) && error.respond_to?(:column)
        location = " at line #{error.line} column #{error.column}"
      end
      cause = error.exception("Invalid JSON#{location}")
      raise UnexpectedResponseError.new('Cannot decode JSON', response: @response), cause:
    end

    def model(type, source)
      values = type.members.to_h do |name|
        kind = TYPES.dig(type, name) || String
        wire = LOOKUP_FIELDS.fetch(name, name.to_s)
        key = type.name.split('::').last
        [name, field(source[wire], kind, key, wire, optional: OPTIONAL[type]&.include?(name))]
      end
      type.new(**values)
    end

    def field(value, kind, owner, wire, optional: false)
      return convert(value, kind, owner, wire) unless value.nil?
      return [].freeze if @response.nil? && kind.is_a?(Array)
      return if optional || @response.nil?

      raise MissingResponseFieldError.new(owner, wire, response: @response)
    end

    def convert(value, kind, owner, wire)
      if kind.is_a?(Array) && value.is_a?(Array)
        return value.map do |item|
          convert(item, kind.first, owner, wire)
        end.freeze
      end
      return model(kind, value) if nested?(kind, value)
      return timestamp(value) if kind == Time
      return value if primitive?(value, kind)

      raise InvalidResponseFieldError.new(owner, wire, response: @response)
    rescue ArgumentError
      raise InvalidResponseFieldError.new(owner, wire, response: @response), cause: ArgumentError.new('Invalid date')
    end

    def nested?(kind, value)
      value.is_a?(Hash) && kind.is_a?(Class) && kind < Data
    end

    def primitive?(value, kind)
      case kind
      when :boolean then [true, false].include?(value)
      else [String, Integer, Hash].include?(kind) && value.is_a?(kind)
      end
    end

    def timestamp(value)
      # Time.iso8601 normalises impossible calendar days.
      raise ArgumentError unless value.is_a?(String) && STAMP.match?(value)

      Date.iso8601(value[0, 10], Date::GREGORIAN)
      Time.iso8601(value).freeze
    end
  end
  private_constant :Reader
end
