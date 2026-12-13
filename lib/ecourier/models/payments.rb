# frozen_string_literal: true

module Ecourier
  # Instructions for settling an invoice.
  # @!attribute [r] payment_means
  #   @return [Array<InvoicePaymentMeansData>, nil] available payment methods.
  # @!attribute [r] payment_terms_note
  #   @return [String, nil] terms, at most 1000 characters.
  InvoicePaymentData = Data.define(:payment_means, :payment_terms_note) do
    # Payment methods and terms can be supplied independently.
    def initialize(payment_means: UNDEFINED, payment_terms_note: UNDEFINED)
      super
    end
  end

  # Transfer method and payee.
  # @!attribute [r] id
  #   @return [Integer, nil] sequence up to 100, discouraged on Peppol and used for multiple means on NemHandel.
  # @!attribute [r] code
  #   @return [String] UNCL 4461 code accepted by the channel.
  # @!attribute [r] account
  #   @return [InvoicePaymentAccountData] payee's account.
  # @!attribute [r] remittance_text
  #   @return [String, nil] reference, at most 200 characters or 20 for DK:BBAN on NemHandel.
  InvoicePaymentMeansData = Data.define(:id, :code, :account, :remittance_text) do
    # Sequence and payment reference are optional.
    def initialize(code:, account:, id: UNDEFINED, remittance_text: UNDEFINED)
      super
    end
  end

  # Destination account for a transfer.
  # @!attribute [r] id
  #   @return [String] account number, at most 100 characters.
  # @!attribute [r] scheme
  #   @return [String] type of account identifier.
  # @!attribute [r] bank_id
  #   @return [String, nil] BIC or four-digit DK:BBAN registration number, at most 100 characters.
  # @!attribute [r] bank_name
  #   @return [String, nil] bank name, at most 200 characters.
  InvoicePaymentAccountData = Data.define(:id, :scheme, :bank_id, :bank_name) do
    # Supply bank details as required for the selected scheme.
    def initialize(id:, scheme:, bank_id: UNDEFINED, bank_name: UNDEFINED)
      super
    end
  end
end
