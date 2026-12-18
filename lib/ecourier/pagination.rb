# frozen_string_literal: true

module Ecourier
  # A single page of results with counts supplied by the API.
  # @!attribute [r] items
  #   @return [Array] records on this page in API order.
  # @!attribute [r] current_page
  #   @return [Integer] one-based page number.
  # @!attribute [r] last_page
  #   @return [Integer] final page number for these filters.
  # @!attribute [r] per_page
  #   @return [Integer] capacity of a full page.
  # @!attribute [r] total
  #   @return [Integer] count across all pages.
  Page = Data.define(:items, :current_page, :last_page, :per_page, :total)

  # Fetches pages on demand. A new traversal starts at page one.
  class Paginator
    include Enumerable

    # @api private
    def initialize(transport, path, type, per_page, **filters)
      raise ArgumentError, 'Missing per_page' if per_page.nil?

      @transport = transport
      @path = path
      @type = type
      @query = filters.compact.transform_keys do |key|
        suffix = '[]' unless %i[signed created_from created_to].include?(key)
        "filter[#{key}]#{suffix}"
      end
      @query['per_page'] = per_page
    end

    # @return [Enumerator] records fetched only as iteration reaches each page
    def items
      enum_for(:each)
    end

    # @yield [item] each record in server order
    # @return [Enumerator, self] a lazy traversal without a block, otherwise this paginator
    def each(&)
      return items unless block_given?

      # Kernel#loop would swallow StopIteration raised by the caller's block.
      number = 1
      last = 1
      while number <= last
        records, last = fetch(number).items(@type)
        records.each(&)
        number += 1
      end
      self
    end

    # @param number [Integer] page to fetch, starting at 1
    # @return [Page] records and counts from one request
    def page(number)
      raise ArgumentError, 'Missing number' if number.nil?

      fetch(number).page(@type)
    end

    private

    def fetch(number)
      Reader.new(@transport.call('GET', @path, query: @query.merge('page' => number)))
    end
  end
end
