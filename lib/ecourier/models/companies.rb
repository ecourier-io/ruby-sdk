# frozen_string_literal: true

module Ecourier
  # Legal entity registered for this team.
  # @!attribute [r] id
  #   @return [String] company identifier.
  # @!attribute [r] name
  #   @return [String] registered legal name.
  # @!attribute [r] mode
  #   @return [String] live or test environment.
  # @!attribute [r] company_no
  #   @return [String] registration number.
  # @!attribute [r] created_at
  #   @return [Time] creation instant.
  # @!attribute [r] updated_at
  #   @return [Time] last change.
  # @!attribute [r] country
  #   @return [String] country of registration.
  # @!attribute [r] authorisation
  #   @return [CompanyAuthorisationData, nil] agreement if created.
  # @!attribute [r] participants
  #   @return [Array<CompanyParticipantData>] network registrations.
  # @!attribute [r] web_url
  #   @return [String] link to the company in the portal.
  CompanyData = Data.define(
    :id, :name, :mode, :company_no, :created_at, :updated_at, :country, :authorisation, :participants, :web_url
  )

  # Summary in a company listing.
  # @!attribute [r] id
  #   @return [String] company identifier.
  # @!attribute [r] name
  #   @return [String] registered legal name.
  # @!attribute [r] country
  #   @return [String] country of registration.
  # @!attribute [r] company_no
  #   @return [String] registration number.
  # @!attribute [r] web_url
  #   @return [String] company page in the portal.
  CompanyListItemData = Data.define(:id, :name, :country, :company_no, :web_url)

  # Signing progress for a company's agreement.
  # @!attribute [r] signed
  #   @return [Boolean] signing recorded, independent of staff review.
  # @!attribute [r] sign_url
  #   @return [String, nil] signing page until completion.
  # @!attribute [r] redirect_url
  #   @return [String, nil] custom destination after signing.
  # @!attribute [r] signer
  #   @return [CompanyAuthorisationSignerData] person signing the agreement.
  CompanyAuthorisationData = Data.define(:signed, :sign_url, :redirect_url, :signer)

  # Person authorised to sign for the company.
  # @!attribute [r] first_name
  #   @return [String] given name, at most 255 characters.
  # @!attribute [r] last_name
  #   @return [String] family name, at most 255 characters.
  # @!attribute [r] title
  #   @return [String] job title, at most 255 characters.
  CompanyAuthorisationSignerData = Data.define(:first_name, :last_name, :title)

  # Network address belonging to the company.
  # @!attribute [r] id
  #   @return [String] eCourier participant ID.
  # @!attribute [r] full_identifier
  #   @return [String] identifier prefixed with its ICD.
  # @!attribute [r] scheme
  #   @return [String] identifier scheme.
  # @!attribute [r] scheme_icd
  #   @return [String] scheme code for Peppol actor identifiers.
  # @!attribute [r] identifier
  #   @return [String] address without the prefix.
  # @!attribute [r] channels
  #   @return [Array<String>] networks registered for this address.
  CompanyParticipantData = Data.define(:id, :full_identifier, :scheme, :scheme_icd, :identifier, :channels)
end
