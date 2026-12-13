# frozen_string_literal: true

module Ecourier
  # Companies registered with the authenticated team.
  class CompaniesResource
    # @api private
    def initialize(transport)
      @transport = transport
    end

    # List the team's companies in alphabetical order. No request until used.
    # @param channel [String, Array<String>] any network with a registered participant
    # @param company_no [String, Array<String>] exact registration numbers
    # @param country [String, Array<String>] countries of registration
    # @param name [String, Array<String>] partial legal names
    # @param signed [Boolean] filter by signing completion
    # @param per_page [Integer] 1 to 100 results per page
    # @return [Paginator] lazy sequence of CompanyListItemData
    def list(channel: nil, company_no: nil, country: nil, name: nil, signed: nil, per_page: 25)
      Paginator.new(
        @transport, '/companies', CompanyListItemData, per_page, channel:, company_no:, country:, name:, signed:
      )
    end

    # Get company details including its participants and signing progress.
    # @param company [String] company ID
    # @return [CompanyData] the registered company
    def find(company)
      Reader.new(get(company)).read(CompanyData)
    end

    # Get the HTTP response for find.
    # @param company [String] company ID
    # @return [Net::HTTPResponse] original company response
    def get(company)
      @transport.call('GET', "/companies/#{Parameters.segment(company, :company)}")
    end

    # Prepare the agreement and direct the standard signer to authorisation.sign_url.
    # Custom signing teams upload a PDF separately. Intermediaries can register participants immediately.
    # @param company [CreateCompanyData] legal entity and optional signing details
    # @return [CompanyData] new registration
    def create(company)
      Reader.new(@transport.call('POST', '/companies', **Payload.json(company, :company))).read(CompanyData)
    end

    # Rename an existing company.
    # @param company [String] company ID
    # @param data [UpdateCompanyData] replacement name
    # @return [CompanyData] updated company
    def update(company, data)
      path = "/companies/#{Parameters.segment(company, :company)}"
      Reader.new(@transport.call('PATCH', path, **Payload.json(data, :data))).read(CompanyData)
    end

    # Submit a signed PDF up to 1 MB under a Custom Signing Agreement. Signing is recorded before staff review.
    # @param company [String] company ID without an existing agreement
    # @param data [SubmitAuthorisationPdfData] PDF and signer details
    # @return [CompanyData] updated company
    def submit_authorisation_pdf(company, data)
      path = "/companies/#{Parameters.segment(company, :company)}/authorisation/pdf"
      Reader.new(@transport.call('POST', path, **Payload.pdf(data))).read(CompanyData)
    end

    # Soft-delete the company and its children. The tree must have no participants.
    # @param company [String] company ID
    # @return [nil] on success
    def delete(company)
      @transport.call('DELETE', "/companies/#{Parameters.segment(company, :company)}")
      nil
    end
  end
end
