# frozen_string_literal: true

# Construct every nested object using its public keyword constructor.
module Invoices
  TYPES = {
    document: Ecourier::InvoiceDocumentData, invoice_document_references: Ecourier::InvoiceDocumentReferenceData,
    supplier: Ecourier::InvoicePartyData, customer: Ecourier::InvoicePartyData,
    participant: Ecourier::ParticipantIdentifier, simplified_address: Ecourier::SimplifiedAddressData,
    contact: Ecourier::InvoiceContactData, lines: Ecourier::InvoiceLineData,
    tax_category: Ecourier::InvoiceTaxCategoryData, payment: Ecourier::InvoicePaymentData,
    payment_means: Ecourier::InvoicePaymentMeansData, account: Ecourier::InvoicePaymentAccountData,
    totals: Ecourier::InvoiceTotalsData
  }.freeze

  private

  def invoice(name, value)
    case value
    when Array then value.map { |item| invoice(name, item) }
    when Hash
      fields = value.to_h { |key, item| [key.to_sym, invoice(key.to_sym, item)] }
      TYPES.fetch(name).new(**fields)
    when String
      %i[issue_date due_date].include?(name) ? Date.iso8601(value) : value
    else value
    end
  end
end
