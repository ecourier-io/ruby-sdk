# frozen_string_literal: true

module Ecourier
  # Leave a nullable field out entirely. Pass nil to send JSON null.
  UNDEFINED = Object.new.freeze

  # Company registration and signing preferences.
  # @!attribute [r] name
  #   @return [String] legal name, at most 255 characters.
  # @!attribute [r] country
  #   @return [String] two-letter country of registration.
  # @!attribute [r] company_no
  #   @return [String] registration number, at most 255 characters.
  # @!attribute [r] signer
  #   @return [CompanyAuthorisationSignerData, nil, Object] required for standard signing, otherwise optional.
  # @!attribute [r] redirect_url
  #   @return [String, nil, Object] optional HTTPS destination after signing, at most 2048 characters.
  CreateCompanyData = Data.define(:name, :country, :company_no, :signer, :redirect_url) do
    # @param name [String] legal name
    # @param country [String] registration country
    # @param company_no [String] company number
    # @param signer [CompanyAuthorisationSignerData, nil] person signing for the company
    # @param redirect_url [String, nil] omit for the default confirmation page
    def initialize(name:, country:, company_no:, signer: UNDEFINED, redirect_url: UNDEFINED)
      super
    end
  end

  # Rename a company.
  # @!attribute [r] name
  #   @return [String] new legal name, at most 255 characters.
  UpdateCompanyData = Data.define(:name)

  # Evidence for teams using custom signing.
  # @!attribute [r] pdf
  #   @return [String] signed PDF bytes, at most 1 MB.
  # @!attribute [r] signer
  #   @return [CompanyAuthorisationSignerData] person who signed this PDF.
  SubmitAuthorisationPdfData = Data.define(:pdf, :signer)
end
