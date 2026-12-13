# frozen_string_literal: true

module Ecourier
  # Discover which documents a participant can receive.
  class LookupResource
    # @api private
    def initialize(transport)
      @transport = transport
    end

    # Look up document types and profiles even when the network has no business card.
    # @param channel [String] network to query
    # @param scheme [String] participant identifier scheme
    # @param participant_id [String] identifier on that network
    # @return [ParticipantLookupData] directory information and capabilities
    def find_participant(channel, scheme, participant_id)
      Reader.new(get(channel, scheme, participant_id)).read(ParticipantLookupData)
    end

    # Get the HTTP response for find_participant.
    # @param channel [String] network to query
    # @param scheme [String] participant identifier scheme
    # @param participant_id [String] identifier on that network
    # @return [Net::HTTPResponse] original lookup response
    def get(channel, scheme, participant_id)
      segments = { channel:, scheme:, participant_id: }.map { |name, value| Parameters.segment(value, name) }
      @transport.call('GET', "/lookup/participants/#{segments.join('/')}")
    end
  end
end
