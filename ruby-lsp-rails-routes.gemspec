# frozen_string_literal: true

require_relative "lib/ruby_lsp/ruby_lsp_rails_routes/version"

Gem::Specification.new do |spec|
  spec.name = "ruby-lsp-rails-routes"
  spec.version = RubyLsp::RailsRoutes::VERSION
  spec.authors = ["aki77"]
  spec.email = ["163168+aki77@users.noreply.github.com"]

  spec.summary = "Ruby LSP add-on for Rails route helpers"
  spec.description = "Provides go-to-definition from *_path / *_url route helpers to the controller action " \
                     "the named route maps to."
  spec.homepage = "https://github.com/aki77/ruby-lsp-rails-routes"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.4"

  spec.metadata["rubygems_mfa_required"] = "true"

  spec.files = Dir.glob("lib/**/*.rb") + %w[README.md LICENSE.txt CHANGELOG.md]
  spec.require_paths = ["lib"]

  spec.add_dependency "ruby-lsp", ">= 0.26.0", "< 0.27.0"
end
