# frozen_string_literal: true

module Ecourier
  # Invoice or credit note to convert to the selected network's XML.
  # @!attribute [r] type
  #   @return [String] invoice or credit note.
  # @!attribute [r] id
  #   @return [String] document number, at most 30 characters.
  # @!attribute [r] uuid
  #   @return [String, nil] NemHandel UUID, generated if omitted. Ignored on Peppol. Does not deduplicate.
  # @!attribute [r] issue_date
  #   @return [Date] document issue date.
  # @!attribute [r] due_date
  #   @return [Date, nil] payment deadline.
  # @!attribute [r] invoice_document_references
  #   @return [Array<InvoiceDocumentReferenceData>, nil] earlier invoices for UBL BillingReference.
  # @!attribute [r] order_reference
  #   @return [String, nil] buyer's order number, at most 100 characters.
  # @!attribute [r] currency
  #   @return [String] currency of every amount.
  # @!attribute [r] supplier
  #   @return [InvoicePartyData] seller details.
  # @!attribute [r] customer
  #   @return [InvoicePartyData] buyer details.
  # @!attribute [r] lines
  #   @return [Array<InvoiceLineData>] at least one item.
  # @!attribute [r] payment
  #   @return [InvoicePaymentData, nil] optional settlement instructions.
  # @!attribute [r] totals
  #   @return [InvoiceTotalsData] amounts for validation.
  InvoiceDocumentData = Data.define(
    :type, :id, :uuid, :issue_date, :due_date, :invoice_document_references, :order_reference,
    :currency, :supplier, :customer, :lines, :payment, :totals
  ) do
    # Supply the documented fields as keywords. Omit payment when no instructions apply.
    def initialize(type:, id:, issue_date:, currency:, supplier:, customer:, lines:, totals:,
                   uuid: UNDEFINED, due_date: UNDEFINED, invoice_document_references: UNDEFINED,
                   order_reference: UNDEFINED, payment: nil)
      super
    end
  end

  # Earlier invoice, for example the invoice credited.
  # @!attribute [r] id
  #   @return [String] earlier invoice number, at most 100 characters.
  # @!attribute [r] issue_date
  #   @return [Date, nil] date of that invoice.
  InvoiceDocumentReferenceData = Data.define(:id, :issue_date) do
    # The invoice number alone is sufficient.
    def initialize(id:, issue_date: UNDEFINED)
      super
    end
  end

  # Supplier or customer on an invoice.
  # @!attribute [r] participant
  #   @return [ParticipantIdentifier] network address.
  # @!attribute [r] name
  #   @return [String] legal name, at most 200 characters.
  # @!attribute [r] simplified_address
  #   @return [SimplifiedAddressData] postal address.
  # @!attribute [r] registration_number
  #   @return [String, nil] company number, at most 50 characters.
  # @!attribute [r] vat_id
  #   @return [String, nil] VAT number, at most 50 characters.
  # @!attribute [r] contact
  #   @return [InvoiceContactData, nil] contact for invoice queries.
  InvoicePartyData = Data.define(:participant, :name, :simplified_address, :registration_number, :vat_id, :contact) do
    # Registration, VAT and contact details can be omitted independently.
    def initialize(participant:, name:, simplified_address:, registration_number: UNDEFINED, vat_id: UNDEFINED,
                   contact: UNDEFINED)
      super
    end
  end

  # Address a participant by scheme and identifier.
  # @!attribute [r] scheme
  #   @return [String] addressing scheme.
  # @!attribute [r] id
  #   @return [String] participant identifier, at most 50 characters.
  ParticipantIdentifier = Data.define(:scheme, :id)

  # Single-line street address with locality.
  # @!attribute [r] street_name
  #   @return [String] street and number, at most 200 characters.
  # @!attribute [r] city
  #   @return [String] locality, at most 100 characters.
  # @!attribute [r] postal_code
  #   @return [String] postal code, at most 20 characters.
  # @!attribute [r] country
  #   @return [String] ISO 3166-1 alpha-2 country code.
  SimplifiedAddressData = Data.define(:street_name, :city, :postal_code, :country)

  # Contact details for an invoice party.
  # @!attribute [r] name
  #   @return [String, nil] contact name, at most 200 characters.
  # @!attribute [r] email
  #   @return [String, nil] email address, at most 200 characters.
  # @!attribute [r] phone
  #   @return [String, nil] phone number, at most 50 characters.
  InvoiceContactData = Data.define(:name, :email, :phone) do
    # Supply any combination of the contact fields.
    def initialize(name: UNDEFINED, email: UNDEFINED, phone: UNDEFINED)
      super
    end
  end

  # One billed item. Decimal fields match ^[+-]?(\d+(\.\d*)?|\.\d+)$.
  # @!attribute [r] id
  #   @return [String] line identifier, at most 100 characters.
  # @!attribute [r] name
  #   @return [String] item name, at most 200 characters.
  # @!attribute [r] description
  #   @return [String, nil] description, at most 1000 characters.
  # @!attribute [r] quantity
  #   @return [String, nil] decimal quantity, at most 50 characters.
  # @!attribute [r] unit_code
  #   @return [String, nil] UN/ECE unit, at most 10 characters. API default C62.
  # @!attribute [r] unit_price
  #   @return [String, nil] decimal price excluding tax, at most 50 characters.
  # @!attribute [r] line_total
  #   @return [String, nil] decimal total excluding tax, at most 50 characters.
  # @!attribute [r] tax_category
  #   @return [InvoiceTaxCategoryData, nil] line tax treatment.
  # @!attribute [r] item_id
  #   @return [String, nil] GTIN matching ^(\d{8}|\d{12,14})$.
  # @!attribute [r] sellers_item_id
  #   @return [String, nil] supplier item number, at most 100 characters.
  # @!attribute [r] buyers_item_id
  #   @return [String, nil] customer item number, at most 100 characters.
  InvoiceLineData = Data.define(
    :id, :name, :description, :quantity, :unit_code, :unit_price, :line_total, :tax_category,
    :item_id, :sellers_item_id, :buyers_item_id
  ) do
    # Only id and name are required. Leave unit_code out to use the network default.
    def initialize(id:, name:, description: UNDEFINED, quantity: UNDEFINED, unit_code: nil, unit_price: UNDEFINED,
                   line_total: UNDEFINED, tax_category: UNDEFINED, item_id: UNDEFINED, sellers_item_id: UNDEFINED,
                   buyers_item_id: UNDEFINED)
      super
    end
  end

  # VAT classification for a line.
  # @!attribute [r] code
  #   @return [String] UNCL 5305 category.
  # @!attribute [r] percent
  #   @return [String, nil] 0 to 100, positive for S, AA, L and M and zero otherwise.
  # @!attribute [r] exemption_reason
  #   @return [String, nil] reason for exemption, at most 500 characters.
  # @!attribute [r] tax_amount
  #   @return [String, nil] at most 50 characters matching ^[+-]?(\d+(\.\d*)?|\.\d+)$ on every line or none.
  InvoiceTaxCategoryData = Data.define(:code, :percent, :exemption_reason, :tax_amount) do
    # Supply a category and the applicable tax details.
    def initialize(code:, percent: UNDEFINED, exemption_reason: UNDEFINED, tax_amount: UNDEFINED)
      super
    end
  end

  # Amounts in document currency, each matching ^[+-]?(\d+(\.\d*)?|\.\d+)$.
  # @!attribute [r] subtotal_amount
  #   @return [String] line extension total, at most 50 characters.
  # @!attribute [r] tax_amount
  #   @return [String] total tax, at most 50 characters.
  # @!attribute [r] total_amount
  #   @return [String] total including tax, at most 50 characters.
  InvoiceTotalsData = Data.define(:subtotal_amount, :tax_amount, :total_amount)
end
