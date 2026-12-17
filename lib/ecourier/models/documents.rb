# frozen_string_literal: true

module Ecourier
  # Snapshot of a sent or received document.
  # @!attribute [r] id
  #   @return [String] document ULID.
  # @!attribute [r] status
  #   @return [String] latest delivery status.
  # @!attribute [r] channel
  #   @return [String] network used for routing.
  # @!attribute [r] mode
  #   @return [String] test or live network.
  # @!attribute [r] direction
  #   @return [String] sent or received.
  # @!attribute [r] type
  #   @return [String] business document kind.
  # @!attribute [r] submission_format
  #   @return [String] original XML or JSON format.
  # @!attribute [r] sender
  #   @return [DocumentParticipantData] originating network address.
  # @!attribute [r] recipient
  #   @return [DocumentParticipantData] destination address.
  # @!attribute [r] latest_e2e_message_uuid
  #   @return [String, nil] latest successful message UUID.
  # @!attribute [r] latest_e2e_transmission_id
  #   @return [String, nil] latest successful network transmission ID.
  # @!attribute [r] company
  #   @return [DocumentCompanyData, nil] linked sender or recipient company.
  # @!attribute [r] web_url
  #   @return [String] link to the portal document.
  # @!attribute [r] created_at
  #   @return [Time] creation instant.
  # @!attribute [r] transmitted_at
  #   @return [Time, nil] transfer between access points.
  # @!attribute [r] ubl
  #   @return [DocumentUblData] extracted document identifiers.
  # @!attribute [r] validation
  #   @return [DocumentValidationData] validation results.
  # @!attribute [r] attempts
  #   @return [Array<DocumentAttemptData>] oldest first, empty for received documents.
  DocumentData = Data.define(
    :id, :status, :channel, :mode, :direction, :type, :submission_format, :sender, :recipient,
    :latest_e2e_message_uuid, :latest_e2e_transmission_id, :company, :web_url, :created_at, :transmitted_at,
    :ubl, :validation, :attempts
  )

  # Identifiers extracted from a listed document.
  # @!attribute [r] id
  #   @return [String, nil] business document number.
  # @!attribute [r] uuid
  #   @return [String, nil] business document UUID.
  DocumentListUblData = Data.define(:id, :uuid)

  # Summary in the team's document history.
  # @!attribute [r] id
  #   @return [String] document ID for further requests.
  # @!attribute [r] status
  #   @return [String] most recent delivery state.
  # @!attribute [r] channel
  #   @return [String] transmission network.
  # @!attribute [r] direction
  #   @return [String] sent or received.
  # @!attribute [r] type
  #   @return [String] business document kind.
  # @!attribute [r] created_at
  #   @return [Time] creation instant.
  # @!attribute [r] company
  #   @return [DocumentCompanyData, nil] linked company.
  # @!attribute [r] ubl
  #   @return [DocumentListUblData] extracted document identifiers.
  # @!attribute [r] web_url
  #   @return [String] link to the portal document.
  DocumentListItemData = Data.define(:id, :status, :channel, :direction, :type, :created_at, :company, :ubl, :web_url)

  # One endpoint of the network transmission.
  # @!attribute [r] full_identifier
  #   @return [String] address with ICD prefix.
  # @!attribute [r] scheme
  #   @return [String] network identifier scheme.
  # @!attribute [r] scheme_icd
  #   @return [String] scheme code for Peppol actor identifiers.
  # @!attribute [r] identifier
  #   @return [String] address without the prefix.
  DocumentParticipantData = Data.define(:full_identifier, :scheme, :scheme_icd, :identifier)

  # Company associated with a document.
  # @!attribute [r] id
  #   @return [String] eCourier company ID.
  # @!attribute [r] name
  #   @return [String] company name.
  DocumentCompanyData = Data.define(:id, :name)

  # Outcome of one delivery attempt.
  # @!attribute [r] status
  #   @return [String] attempt outcome.
  # @!attribute [r] error_message
  #   @return [String, nil] explanation of a failed attempt.
  # @!attribute [r] e2e_message_uuid
  #   @return [String] end-to-end message UUID.
  # @!attribute [r] e2e_transmission_id
  #   @return [String, nil] network ID on success.
  # @!attribute [r] created_at
  #   @return [Time] start of the attempt.
  DocumentAttemptData = Data.define(:status, :error_message, :e2e_message_uuid, :e2e_transmission_id, :created_at)

  # Metadata extracted from the UBL document.
  # @!attribute [r] id
  #   @return [String, nil] business document number.
  # @!attribute [r] uuid
  #   @return [String, nil] document instance UUID.
  # @!attribute [r] profile_id
  #   @return [String, nil] business process profile.
  # @!attribute [r] customization_id
  #   @return [String, nil] UBL customization.
  DocumentUblData = Data.define(:id, :uuid, :profile_id, :customization_id)

  # Outcome of schema and rule checks.
  # @!attribute [r] errors
  #   @return [Array<DocumentValidationIssueData>] issues preventing delivery.
  # @!attribute [r] warnings
  #   @return [Array<DocumentValidationIssueData>] noncritical issues.
  DocumentValidationData = Data.define(:errors, :warnings)

  # One problem found in a document.
  # @!attribute [r] code
  #   @return [String, nil] machine-readable rule identifier.
  # @!attribute [r] message
  #   @return [String] explanation for the sender.
  # @!attribute [r] location
  #   @return [String, nil] XPath or XML line number.
  DocumentValidationIssueData = Data.define(:code, :message, :location)

  # Receipt for a submission.
  # @!attribute [r] id
  #   @return [String] document identifier for status checks.
  SendDocumentData = Data.define(:id)
end
