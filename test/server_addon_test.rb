# frozen_string_literal: true

require_relative "test_helper"

# server_addon.rb expects RubyLsp::Rails::ServerAddon (defined only in the rails runner process)
# and ActiveSupport's String#camelize/#constantize. Both are stubbed here so the resolution logic
# can be tested in isolation, without booting a Rails app.
module RubyLsp
  module Rails
    class ServerAddon
      def initialize(*); end
    end
  end
end

class String
  def camelize
    split("/").map { |part| part.split("_").map(&:capitalize).join }.join("::")
  end

  def constantize
    Object.const_get(self)
  end
end

require_relative "../lib/ruby_lsp/ruby_lsp_rails_routes/server_addon"

# A top-level controller whose action has an explicit `def`, so that "users_controller".camelize
# .constantize resolves to it and instance_method(:index).source_location points at this file.
class UsersController
  def index; end
end

module RubyLsp
  module RailsRoutes
    class ServerAddonTest < Minitest::Test
      Route = Struct.new(:defaults)

      def setup
        @addon = ServerAddon.new
      end

      def test_resolves_a_route_to_its_action_source_location
        stub_route("users", { controller: "users", action: "index" }) do
          result = @addon.send(:action_location, "users_path")

          file, line = UsersController.instance_method(:index).source_location

          assert_equal({ location: "#{file}:#{line}" }, result)
        end
      end

      def test_url_suffix_is_also_resolved
        stub_route("users", { controller: "users", action: "index" }) do
          refute_nil(@addon.send(:action_location, "users_url"))
        end
      end

      def test_unknown_route_returns_nil
        stub_route("users", { controller: "users", action: "index" }) do
          assert_nil(@addon.send(:action_location, "unknown_path"))
        end
      end

      def test_route_without_controller_or_action_returns_nil
        stub_route("redirected", { action: "index" }) do
          assert_nil(@addon.send(:action_location, "redirected_path"))
        end
      end

      def test_missing_controller_constant_returns_nil
        stub_route("ghosts", { controller: "ghosts", action: "index" }) do
          assert_nil(@addon.send(:action_location, "ghosts_path"))
        end
      end

      private

      # Stubs Rails.application.routes.named_routes.get(key) to return a route with the given
      # defaults for `key`, and nil otherwise.
      def stub_route(key, defaults)
        route = Route.new(defaults)
        named_routes = Object.new
        named_routes.define_singleton_method(:get) { |k| k == key ? route : nil }
        routes = Object.new
        routes.define_singleton_method(:named_routes) { named_routes }
        application = Object.new
        application.define_singleton_method(:routes) { routes }
        # respond_to?(:reload_routes_unless_loaded) must be false so the production guard is skipped.
        application.define_singleton_method(:respond_to?) { |m, *| m == :routes }

        rails = Object.new
        rails.define_singleton_method(:application) { application }
        Object.const_set(:Rails, rails)
        yield
      ensure
        Object.send(:remove_const, :Rails) if Object.const_defined?(:Rails)
      end
    end
  end
end
