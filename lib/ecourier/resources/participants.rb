# frozen_string_literal: true

module Ecourier
  # Network registrations in the team's current mode.
  class ParticipantsResource
    # @api private
    def initialize(transport)
      @transport = transport
    end

    # List participants. No request until used.
    # @param company_id [String, Array<String>] exact owner IDs
    # @param scheme [String, Array<String>] matching identifier schemes
    # @param channel [String, Array<String>] any of the selected networks
    # @param per_page [Integer] 1 to 100 results per page
    # @return [Paginator] lazy sequence of ParticipantData
    def list(company_id: nil, scheme: nil, channel: nil, per_page: 25)
      Paginator.new(@transport, '/participants', ParticipantData, per_page, company_id:, scheme:, channel:)
    end

    # Get a participant's details.
    # @param participant [String] eCourier participant ID
    # @return [ParticipantData] current registration
    def find(participant)
      Reader.new(get(participant)).read(ParticipantData)
    end

    # Get the HTTP response for find.
    # @param participant [String] eCourier participant ID
    # @return [Net::HTTPResponse] original registration response
    def get(participant)
      @transport.call('GET', path(participant))
    end

    # Queue registration for an authorised company. Check activation in the portal.
    # @param participant [CreateParticipantData] address and networks
    # @return [ParticipantData] newly created registration
    def create(participant)
      payload = Payload.json(participant, :participant)
      Reader.new(@transport.call('POST', '/participants', **payload)).read(ParticipantData)
    end

    # Update channels or capability set, preserving omitted fields.
    # @param participant [String] eCourier participant ID from creation
    # @param data [UpdateParticipantData] registration changes
    # @return [ParticipantData] updated registration
    def update(participant, data)
      Reader.new(@transport.call('PATCH', path(participant), **Payload.json(data, :data))).read(ParticipantData)
    end

    # Remove the participant.
    # @param participant [String] eCourier participant ID
    # @return [nil] on success
    def delete(participant)
      @transport.call('DELETE', path(participant))
      nil
    end

    private

    def path(participant)
      "/participants/#{Parameters.segment(participant, :participant)}"
    end
  end
end
