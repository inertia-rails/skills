# frozen_string_literal: true

require_relative "lib/rails-hyperdrive-inertia/version"

Gem::Specification.new do |spec|
  spec.name        = "rails-hyperdrive-inertia"
  spec.version     = RailsHyperdriveInertia::VERSION
  spec.authors     = ["Svyatoslav Kryukov"]
  spec.summary     = "Inertia Rails skills as a rails-hyperdrive companion gem."
  spec.description = "Ships the inertia-rails/skills collection (architecture, controllers, " \
                     "forms, pages, TypeScript, testing, shadcn, and Alba patterns for " \
                     "Rails + Inertia.js with React, Vue 3, or Svelte) as a rails-hyperdrive " \
                     "companion. Skills install only into apps that bundle inertia_rails."
  spec.homepage    = "https://github.com/inertia-rails/skills"
  spec.license     = "MIT"
  spec.required_ruby_version = ">= 3.2"

  spec.files = Dir["lib/**/*", "skills/**/*", "hyperdrive.yml", "LICENSE", "README.md"]
  spec.require_paths = ["lib"]

  spec.metadata["source_code_uri"] = spec.homepage
  spec.metadata["rubygems_mfa_required"] = "true"

  # Pre-install discovery hint; authoritative gating lives in hyperdrive.yml.
  spec.metadata["hyperdrive_targets"] = "inertia_rails"
  spec.metadata["hyperdrive_artifacts"] = "skill"
end
