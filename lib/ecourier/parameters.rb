# frozen_string_literal: true

module Ecourier
  # Encode just one path segment, preserving every separator in an identifier as data.
  module Parameters
    TOKEN = /\A[!#$%&'*+.^_`|~0-9A-Za-z-]+\z/

    # Check the request target before attaching credentials.
    def self.request(method, path, query)
      raise ArgumentError, 'Invalid method' unless method.is_a?(String) && method.b.match?(TOKEN)
      raise ArgumentError, 'Invalid path' unless path.is_a?(String) && !path.b.match?(/[\x00-\x20#\x7f\\]/)

      check_path(path.partition('?').first)
      check_query(query) unless query.nil?
    end

    # A query repeats the same key for each element of an array.
    def self.check_query(query)
      raise ArgumentError, 'Invalid query' unless query.is_a?(Hash)

      query.each do |key, value|
        valid = value.is_a?(String) || (value.is_a?(Array) && value.all?(String))
        raise ArgumentError, 'Invalid query' unless key.is_a?(String) && valid
      end
    end

    # Routers can resolve dot segments before or after decoding separators.
    # A slash inside an encoded identifier may still be data at that point.
    def self.check_path(path)
      raise ArgumentError, 'Invalid path' unless URI::RFC2396_PARSER.unescape(path).valid_encoding?

      paths = [path.b.gsub(/%2e/i, '.')]
      [/%2f/i, /%5c/i].each do |separator|
        paths += paths.map { |candidate| candidate.gsub(separator, '/') } if paths.first.match?(separator)
      end
      paths.each { |candidate| check_depth(candidate) }
    end

    # Reject even a temporary departure from the configured API root.
    def self.check_depth(path)
      depth = 0
      path.split('/').each do |segment|
        next if segment.empty? || segment == '.'

        depth += segment == '..' ? -1 : 1
        raise ArgumentError, 'Invalid path' if depth.negative?
      end
    end
    private_class_method :check_depth

    # Reject navigation segments before percent encoding.
    def self.segment(value, name)
      raise ArgumentError, "Invalid #{name}" unless value.is_a?(String) && !['', '.', '..'].include?(value)

      URI.encode_www_form_component(value).gsub('+', '%20')
    end
  end
  private_constant :Parameters
end
