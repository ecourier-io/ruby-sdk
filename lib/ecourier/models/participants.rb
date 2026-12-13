# frozen_string_literal: true

module Ecourier
  # Register a company's address on one or more channels.
  # @!attribute [r] company_id
  #   @return [String] owning company ID.
  # @!attribute [r] scheme
  #   @return [String] participant identifier scheme.
  # @!attribute [r] identifier
  #   @return [String, nil] network address, at most 50 characters. Required except for automatic GLN assignment.
  # @!attribute [r] channels
  #   @return [Array<String>] at least one network.
  # @!attribute [r] capability_set_id
  #   @return [String, nil] capability set, nil for the default.
  CreateParticipantData = Data.define(:company_id, :scheme, :identifier, :channels, :capability_set_id) do
    # Leave identifier unset or nil for an automatically assigned GLN.
    def initialize(company_id:, scheme:, channels:, identifier: UNDEFINED, capability_set_id: UNDEFINED)
      super
    end
  end

  # Changes to an existing registration. Omitted fields keep their current values.
  # @!attribute [r] channels
  #   @return [Array<String>, nil] replacement list of at least one channel. Unlisted channels are removed.
  # @!attribute [r] capability_set_id
  #   @return [String, nil] new set, or nil to reset to the default.
  UpdateParticipantData = Data.define(:channels, :capability_set_id) do
    # Pass only the fields to change.
    def initialize(channels: nil, capability_set_id: UNDEFINED)
      super
    end
  end

  # A company's configured registration. Check activation separately in the portal.
  # @!attribute [r] id
  #   @return [String] eCourier participant ID.
  # @!attribute [r] company
  #   @return [ParticipantCompanyData] registered owner.
  # @!attribute [r] capability_set
  #   @return [ParticipantCapabilitySetData, nil] selected set, nil for the default.
  # @!attribute [r] mode
  #   @return [String] live or test environment.
  # @!attribute [r] scheme
  #   @return [String] addressing scheme.
  # @!attribute [r] scheme_icd
  #   @return [String] scheme code for Peppol actor identifiers.
  # @!attribute [r] identifier
  #   @return [String] network address without a prefix.
  # @!attribute [r] full_identifier
  #   @return [String] address with ICD prefix.
  # @!attribute [r] channels
  #   @return [Array<String>] networks configured for asynchronous registration.
  # @!attribute [r] created_at
  #   @return [Time] creation instant.
  # @!attribute [r] updated_at
  #   @return [Time] last change.
  # @!attribute [r] web_url
  #   @return [String] participants tab of the owning company's portal page.
  ParticipantData = Data.define(
    :id, :company, :capability_set, :mode, :scheme, :scheme_icd, :identifier, :full_identifier,
    :channels, :created_at, :updated_at, :web_url
  )

  # Legal entity behind a registration.
  # @!attribute [r] id
  #   @return [String] company ID.
  # @!attribute [r] name
  #   @return [String] registered legal name.
  ParticipantCompanyData = Data.define(:id, :name)

  # Configuration of the participant's receiving capabilities.
  # @!attribute [r] id
  #   @return [String] capability set ID.
  # @!attribute [r] name
  #   @return [String] label for the set.
  ParticipantCapabilitySetData = Data.define(:id, :name)
end
