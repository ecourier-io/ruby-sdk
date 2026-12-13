# frozen_string_literal: true

require_relative 'support/local_test'
require_relative 'conformance/comparison'
require_relative 'conformance/exchanges'

# Regression checks for comparisons made by the conformance runner.
class ComparisonTest < Minitest::Test
  include Comparison
  include Exchanges

  def test_segment_decoding_without_uri_warnings
    assert_silent do
      assert_equal ['', 'a/b', 'c+d'], segments('/a%2Fb/c+d')
    end
  end

  def test_absent_validation_field_cannot_be_present_with_nil
    response = Net::HTTPResponse.new('1.1', '422', 'Invalid')
    error = Ecourier::ValidationError.new('invalid', response:, errors: { 'country' => nil })
    failure = assert_raises(Minitest::Assertion) do
      compare_error({ 'type' => 'validation', 'fields' => { 'country' => nil } }, error)
    end
    assert_equal 'expect.error.fields.country', failure.message.split(' | ').first
  end
end
