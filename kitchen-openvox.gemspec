# frozen_string_literal: true

require_relative "lib/kitchen/openvox/version"

Gem::Specification.new do |spec|
  spec.name = "kitchen-openvox"
  spec.version = Kitchen::Openvox::VERSION
  spec.authors = ["Test Kitchen contributors"]
  spec.summary = "Apply a standalone OpenVox manifest through a Test Kitchen transport"
  spec.homepage = "https://github.com/test-kitchen/kitchen-openvox"
  spec.license = "Apache-2.0"
  spec.files = Dir["lib/**/*.rb", "examples/kitchen.yml", "examples/site.pp", "LICENSE", "README.md"]
  spec.required_ruby_version = ">= 4.0"
  spec.add_dependency "test-kitchen", "~> 5.0"
end
