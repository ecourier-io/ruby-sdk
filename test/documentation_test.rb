# frozen_string_literal: true

require 'minitest/autorun'
require 'ecourier'

# RuboCop checks class and method comments. Also check readers created by Data and attr_reader.
class DocumentationTest < Minitest::Test
  def test_public_constants
    Ecourier.constants(false).each do |name|
      notes = comment(*Ecourier.const_source_location(name))
      refute_empty notes, name.to_s
      type = Ecourier.const_get(name)
      next unless type.is_a?(Module)

      type.constants(false).each do |key|
        refute_empty comment(*type.const_source_location(key)), "#{name}::#{key}"
      end
    end
  end

  def test_data_readers
    constants = Ecourier.constants(false).map { |name| Ecourier.const_get(name) }
    records = constants.grep(Class).select { |type| type < Data }
    records.each do |type|
      notes = comment(*Ecourier.const_source_location(type.name.split('::').last))
      notes += comment(*Ecourier.const_source_location(:WebhookEvent)) if type < Ecourier::WebhookEvent
      type.members.each do |key|
        assert_match(/@!attribute \[r\] #{key}\n\s*#\s+@return \[.+\] .+/, notes, "#{type}##{key}")
      end
    end
  end

  def test_method_parameters
    Ecourier.constants(false).each do |name|
      type = Ecourier.const_get(name)
      next unless type.is_a?(Module)
      next if type.is_a?(Class) && type < Data

      type.singleton_methods(false).each { |key| documented(type.method(key)) }
      type.public_instance_methods(false).each { |key| documented(type.instance_method(key)) }
      documented(type.instance_method(:initialize)) if type.private_method_defined?(:initialize, false)
    end
  end

  def test_line_lengths
    Dir['{lib,test}/**/*.rb', 'Rakefile', 'Gemfile', '*.gemspec'].each do |file|
      File.foreach(file, chomp: true).with_index(1) do |line, index|
        flunk "#{file}:#{index} exceeds 120 characters" if line.length > 120
      end
    end
  end

  private

  def comment(file, number)
    File.readlines(file).take(number - 1).reverse.take_while { |line| line.lstrip.start_with?('#') }.reverse.join
  end

  def documented(method)
    notes = comment(*method.source_location)
    refute_empty notes, method.to_s
    return if notes.include?('@api private')

    method.parameters.each do |kind, key|
      next if kind == :block

      assert_includes notes, "@param #{key} ", method.to_s
    end
  end
end
