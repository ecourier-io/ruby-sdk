# frozen_string_literal: true

require 'securerandom'

module Ecourier
  # Convert model values before JSON generation can silently stringify them.
  class Payload
    # Data also represents application records. Only these models have a JSON wire format.
    JSON_MODELS = [
      CreateCompanyData, UpdateCompanyData, CompanyAuthorisationSignerData,
      CreateParticipantData, UpdateParticipantData, InvoiceDocumentData, InvoiceDocumentReferenceData,
      InvoicePartyData, ParticipantIdentifier, SimplifiedAddressData, InvoiceContactData, InvoiceLineData,
      InvoiceTaxCategoryData, InvoiceTotalsData, InvoicePaymentData, InvoicePaymentMeansData, InvoicePaymentAccountData
    ].freeze

    # Keep raw JSON separate from typed conversion, including top-level null.
    def self.raw(headers, json, body)
      fields = custom_headers(headers)
      raise ArgumentError, 'Invalid body' unless body.nil? || body.is_a?(String)

      return { headers: fields, body: body&.b } if json.equal?(UNDEFINED)

      raise ArgumentError, 'Choose json or body' unless body.nil?

      fields['Content-Type'] = 'application/json' unless fields.keys.any? { |key| key.to_s.casecmp?('Content-Type') }
      { headers: fields, body: encode_raw(json) }
    end

    # Raw JSON may legitimately exceed the generator's default nesting limit.
    def self.encode_raw(json)
      JSON.generate(new(raw: true).convert(json, 'json'), max_nesting: false)
    rescue SystemStackError, JSON::NestingError
      # The available stack varies by runtime and by the caller's own nesting.
      raise ArgumentError, 'Nesting too deep in json', cause: nil
    end
    private_class_method :encode_raw

    # The transport owns authentication, client identity and the destination.
    def self.custom_headers(headers)
      raise ArgumentError, 'Invalid headers' unless headers.nil? || headers.is_a?(Hash)

      headers.to_h.reject do |key, _|
        key.is_a?(String) && %w[host authorization user-agent].include?(key.downcase)
      end
    end

    # Raw requests accept only JSON values.
    def initialize(raw: false)
      @raw = raw
      @ancestors = {}.compare_by_identity
    end

    # Encode a required model argument, preserving explicit nulls.
    def self.json(model, name)
      raise ArgumentError, "Missing #{name}" if model.nil?

      { body: JSON.generate(new.convert(model, name.to_s)), headers: { 'Content-Type' => 'application/json' } }
    end

    # Encode signed PDF bytes without running them through a text codec.
    def self.pdf(data)
      raise ArgumentError, 'Invalid data' unless data.instance_of?(SubmitAuthorisationPdfData)
      raise ArgumentError, 'Missing data.pdf' unless data.pdf.is_a?(String)
      raise ArgumentError, 'Missing data.signer' unless data.signer.instance_of?(CompanyAuthorisationSignerData)

      boundary = SecureRandom.hex(24)
      body = +"--#{boundary}\r\nContent-Disposition: form-data; name=\"pdf\"; filename=\"agreement.pdf\"\r\n".b
      body << "Content-Type: application/pdf\r\n\r\n" << data.pdf.b
      new.convert(data.signer, 'data.signer').each do |key, value|
        raise ArgumentError, "Invalid data.signer.#{key}" unless value.is_a?(String)

        body << "\r\n--#{boundary}\r\nContent-Disposition: form-data; name=\"signer[#{key}]\"\r\n\r\n" << value.b
      end
      body << "\r\n--#{boundary}--\r\n"
      { body:, headers: { 'Content-Type' => "multipart/form-data; boundary=#{boundary}" } }
    end

    # Preserve the caller's path through nested objects and arrays.
    def convert(value, path)
      return scalar(value, path) unless value.is_a?(Array) || value.is_a?(Hash) || value.is_a?(Data)
      raise ArgumentError, "Circular reference at #{path}" if @ancestors.key?(value)

      # Sharing a record across siblings is fine. Only an ancestor makes a cycle.
      @ancestors[value] = true
      begin
        container(value, path)
      ensure
        @ancestors.delete(value)
      end
    end

    private

    def container(value, path)
      case value
      when Data
        raise ArgumentError, "Invalid #{path} (Data)" if @raw || !JSON_MODELS.include?(value.class)

        fields(value, path)
      when Hash
        object(value, path)
      when Array
        value.map.with_index { |item, index| convert(item, "#{path}[#{index}]") }
      end
    end

    def object(value, path)
      value.each_with_object({}) do |(key, item), result|
        raise ArgumentError, "Invalid key in #{path}" unless key.is_a?(String)

        text = scalar(key, "key in #{path}")
        # Distinct Ruby keys can represent the same text after UTF-8 conversion.
        raise ArgumentError, "Duplicate key in #{path}" if result.key?(text)

        result[text] = convert(item, path.empty? ? text : "#{path}.#{text}")
      end
    end

    def fields(model, path)
      model.to_h.each_with_object({}) do |(key, item), result|
        next if item.equal?(UNDEFINED) || (item.nil? && omitted?(model, key))

        item = item.iso8601 if %i[issue_date due_date].include?(key) && item.instance_of?(Date)
        result[key] = convert(item, "#{path}.#{key}")
      end
    end

    def omitted?(model, key)
      %i[unit_code payment].include?(key) || (model.is_a?(UpdateParticipantData) && key == :channels)
    end

    def scalar(value, path)
      case value
      when Integer, true, false, nil then return value
      when Float then return value if value.finite?
      when String
        text = value.encoding == Encoding::BINARY ? value.dup.force_encoding(Encoding::UTF_8) : value.encode('UTF-8')
        return text if text.valid_encoding?
      end
      raise ArgumentError, "Invalid #{path} (#{value.class})"
    rescue EncodingError
      # Conversion diagnostics can quote the offending input.
      raise ArgumentError, "Invalid #{path} (String)", cause: nil
    end
  end
  private_constant :Payload
end
