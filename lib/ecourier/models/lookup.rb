# frozen_string_literal: true

module Ecourier
  # Receiving capabilities and any business card supplied by the directory.
  # @!attribute [r] channel
  #   @return [String] network queried.
  # @!attribute [r] mode
  #   @return [String] live or test directory.
  # @!attribute [r] entity_name
  #   @return [String, nil] registered name when a card exists.
  # @!attribute [r] country
  #   @return [String, nil] country of registration if known.
  # @!attribute [r] registration_date
  #   @return [String, nil] registration date as YYYY-MM-DD when available.
  # @!attribute [r] org_no
  #   @return [String, nil] organisation number, often absent on Peppol.
  # @!attribute [r] registry_url
  #   @return [String] directory details or Peppol registration if there is no card.
  # @!attribute [r] geo_info
  #   @return [String, nil] location in the participant's own words.
  # @!attribute [r] additional_info
  #   @return [String, nil] additional business card text.
  # @!attribute [r] websites
  #   @return [Array<String>] websites listed on the card.
  # @!attribute [r] contacts
  #   @return [Array<ParticipantLookupContactData>] published contact details.
  # @!attribute [r] document_types
  #   @return [Array<ParticipantLookupDocumentTypeData>] registered document types and profiles.
  ParticipantLookupData = Data.define(
    :channel, :mode, :entity_name, :country, :registration_date, :org_no, :registry_url,
    :geo_info, :additional_info, :websites, :contacts, :document_types
  )

  # Business card contact. Each field can be absent independently.
  # @!attribute [r] type
  #   @return [String, nil] free-text role as supplied.
  # @!attribute [r] name
  #   @return [String, nil] contact name.
  # @!attribute [r] phone_number
  #   @return [String, nil] published telephone number.
  # @!attribute [r] email
  #   @return [String, nil] published email address.
  ParticipantLookupContactData = Data.define(:type, :name, :phone_number, :email)

  # One document type this address can receive.
  # @!attribute [r] id
  #   @return [String] registered document type identifier.
  # @!attribute [r] type
  #   @return [String] business document kind, Other when unrecognised.
  # @!attribute [r] name
  #   @return [String, nil] human-readable type label when known.
  # @!attribute [r] profiles
  #   @return [Array<ParticipantLookupProfileData>] accepted processes for this type.
  ParticipantLookupDocumentTypeData = Data.define(:id, :type, :name, :profiles)

  # Business process advertised by the recipient.
  # @!attribute [r] id
  #   @return [String] registered process identifier.
  # @!attribute [r] name
  #   @return [String, nil] recognised profile label.
  # @!attribute [r] supported
  #   @return [Boolean] whether eCourier supports this profile.
  ParticipantLookupProfileData = Data.define(:id, :name, :supported)
end
