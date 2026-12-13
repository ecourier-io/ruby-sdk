# frozen_string_literal: true

# Build a complete invoice independently of the expected wire representation.
module Invoice
  include Ecourier

  ADDRESS = { street_name: 'Quay 8', city: 'Aarhus', postal_code: '8000', country: 'DK' }.freeze
  IDENTIFIER = { scheme: 'DK:CVR', id: '12345678' }.freeze
  CONTACT = { name: 'Kim', email: 'kim@example.org', phone: '12345' }.freeze
  PARTY = {
    participant: IDENTIFIER, name: 'Ferry', simplified_address: ADDRESS,
    registration_number: '12345678', vat_id: 'DK12345678', contact: CONTACT
  }.freeze
  ACCOUNT = { id: '123', scheme: 'DK:BBAN', bank_id: '1234', bank_name: 'Bank' }.freeze
  MEANS = { id: 1, code: '30', account: ACCOUNT, remittance_text: 'Transfer' }.freeze
  PAYMENT = { payment_means: [MEANS], payment_terms_note: 'Net 30' }.freeze
  TAX = { code: 'S', percent: '25', exemption_reason: nil, tax_amount: '2.50' }.freeze
  LINE = {
    id: 'L1', name: 'Timber', description: 'Pine', quantity: '2.00', unit_code: 'C62', unit_price: '5.00',
    line_total: '10.00', tax_category: TAX, item_id: '12345678', sellers_item_id: 'P1', buyers_item_id: 'Q2'
  }.freeze
  TOTALS = { subtotal_amount: '10.00', tax_amount: '2.50', total_amount: '12.50' }.freeze
  REFERENCE = { id: 'Original', issue_date: '2026-02-01' }.freeze
  DOCUMENT = {
    type: 'CreditNote', id: 'Correction', uuid: 'bca13c67-58eb-4466-a633-fd38a1517f12', issue_date: '2026-03-01',
    due_date: '2026-03-31', invoice_document_references: [REFERENCE], order_reference: 'PO123', currency: 'DKK',
    supplier: PARTY, customer: PARTY, lines: [LINE], payment: PAYMENT, totals: TOTALS
  }.freeze

  private

  def invoice
    reference = InvoiceDocumentReferenceData.new(id: 'Original', issue_date: Date.new(2026, 2, 1))
    InvoiceDocumentData.new(
      type: InvoiceDocumentType::CREDIT_NOTE, id: 'Correction', uuid: DOCUMENT[:uuid],
      issue_date: Date.new(2026, 3, 1), due_date: Date.new(2026, 3, 31),
      invoice_document_references: [reference], order_reference: 'PO123', currency: Currency::DKK,
      supplier: party, customer: party, lines: [line], payment:, totals: InvoiceTotalsData.new(**TOTALS)
    )
  end

  def line
    InvoiceLineData.new(**LINE, tax_category: InvoiceTaxCategoryData.new(**TAX))
  end

  def payment
    account = InvoicePaymentAccountData.new(**ACCOUNT)
    means = InvoicePaymentMeansData.new(**MEANS, account:)
    InvoicePaymentData.new(payment_means: [means], payment_terms_note: 'Net 30')
  end

  def party
    InvoicePartyData.new(**PARTY, participant: ParticipantIdentifier.new(**IDENTIFIER),
                                  simplified_address: SimplifiedAddressData.new(**ADDRESS),
                                  contact: InvoiceContactData.new(**CONTACT))
  end
end
