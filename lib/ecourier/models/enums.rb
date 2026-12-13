# frozen_string_literal: true

module Ecourier
  # Networks available for sending and receiving documents.
  module Channel
    # International electronic invoicing network.
    PEPPOL = 'Peppol'
    # Danish network.
    NEM_HANDEL = 'NemHandel'
  end

  # The key selects which environment receives requests.
  module Mode
    # Real recipients.
    LIVE = 'Live'
    # Test networks.
    TEST = 'Test'
  end
end
