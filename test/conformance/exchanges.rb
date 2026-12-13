# frozen_string_literal: true

# Compare the actual request target, headers and body independently of the reply.
module Exchanges
  private

  def file(data)
    File.binread(File.join(self.class::ROOT, 'files', data.fetch('file')))
  end

  def answer(socket, index)
    reply = @exchanges.dig(index, 'response') || { 'status' => 500 }
    return if reply['disconnect']

    headers = reply.fetch('headers', {})
    bytes = reply['body'] ? file(reply['body']) : ''
    if reply.key?('json')
      bytes = JSON.generate(reply['json'])
      headers = { 'Content-Type' => 'application/json' }.merge(headers)
    end
    Server.reply(socket, status: reply.fetch('status'), headers:, bytes:, cut: reply['cut_off'])
  end

  def segments(path)
    path.split('/', -1).map { |segment| URI::RFC2396_PARSER.unescape(segment) }
  end

  def requests(observed)
    size = [@exchanges.length, observed.length].min
    size.times do |index|
      request(@exchanges[index].fetch('request'), observed[index], "exchanges[#{index}].request")
    end
    check("exchanges[#{size}]", @exchanges.size == observed.size)
  end

  def request(expected, actual, path)
    target, query = actual.target.split('?', 2)
    check("#{path}.method", expected.fetch('method') == actual.verb)
    check("#{path}.path", segments("/v1#{expected.fetch('path')}") == segments(target))
    pairs = URI.decode_www_form(query.to_s).group_by(&:first).transform_values { |values| values.map(&:last) }
    wanted = expected.fetch('query', {}).transform_values { |values| Array(values) }
    check("#{path}.query", pairs == wanted, pairs.inspect)
    headers(expected.fetch('headers', {}), actual.headers, "#{path}.headers")
    body(expected, actual, path)
  end

  def headers(expected, received, path)
    check(path, received['authorization'] == 'Bearer test-api-key')
    expected.each do |name, value|
      actual = received[name.downcase]
      value = Regexp.new("\\A(?:#{value.fetch('matches')})\\z") if value.is_a?(Hash)
      check(path, value.is_a?(Regexp) ? value.match?(actual) : value == actual, "header #{name}")
    end
  end

  def body(expected, actual, path)
    if expected.key?('json')
      check("#{path}.json", JSON.parse(actual.body) == expected['json'])
    elsif expected['form']
      form(expected['form'], actual, "#{path}.form")
    elsif expected['body']
      check("#{path}.body", file(expected['body']) == actual.body)
    else
      kind = actual.headers['content-type'].to_s.include?('json') ? 'json' : 'body'
      check("#{path}.#{kind}", actual.body.empty?)
    end
  rescue JSON::ParserError
    check("#{path}.json", false)
  end

  def form(expected, actual, path)
    boundary = actual.headers['content-type'].to_s[/boundary="?([^";]+)/, 1]
    check(path, boundary)
    parts = actual.body.split("--#{boundary}")[1...-1]
    check(path, parts.size == expected.size)
    remaining = expected.dup
    parts.each do |part|
      headers, bytes = part.delete_suffix("\r\n").split("\r\n\r\n", 2)
      name = headers[/\bname="([^"]+)"/, 1]
      value = remaining.delete(name)
      check(path, value)
      if value.is_a?(Hash)
        filename = headers[/filename="([^"]+)"/, 1]
        check(path, filename && (value['filename'] == '*' || filename == value['filename']))
        check(path, file(value) == bytes)
      else
        check(path, value.b == bytes)
      end
    end
  end
end
