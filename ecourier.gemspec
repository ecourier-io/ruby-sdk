# frozen_string_literal: true

require_relative 'lib/ecourier/version'

Gem::Specification.new do |spec|
  spec.name = 'ecourier'
  spec.version = Ecourier::VERSION
  spec.authors = ['eCourier ApS']
  spec.summary = 'Ruby client for eCourier electronic document delivery'
  spec.description = 'Send and receive documents over Peppol and NemHandel, manage participants and verify webhooks.'
  spec.homepage = 'https://github.com/ecourier-io/ruby-sdk'
  spec.metadata = {
    'source_code_uri' => spec.homepage,
    'documentation_uri' => 'https://docs.ecourier.io/',
    'bug_tracker_uri' => "#{spec.homepage}/issues",
    'allowed_push_host' => 'https://rubygems.org',
    'rubygems_mfa_required' => 'true'
  }
  spec.license = 'MIT'
  spec.required_ruby_version = '>= 3.3'
  spec.files = Dir['lib/**/*.rb'] + %w[LICENSE README.md]
  spec.require_paths = ['lib']
end
