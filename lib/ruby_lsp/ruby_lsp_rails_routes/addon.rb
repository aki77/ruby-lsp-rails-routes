# frozen_string_literal: true

require_relative "version"
require_relative "util"
require_relative "definition"
# NOTE: server_addon.rb is intentionally NOT required here. Its base class
# RubyLsp::Rails::ServerAddon only exists in the rails runner process, which loads the file via
# register_server_addon. Requiring it here would fail to load this add-on in the LSP process.

module RubyLsp
  module RailsRoutes
    # Ruby LSP add-on that adds go-to-definition from *_path / *_url route helpers to the
    # controller action the named route maps to. Works alongside ruby-lsp-rails, whose own
    # Definition listener contributes the routes.rb declaration; this add-on only adds the action
    # location as an extra candidate.
    class Addon < ::RubyLsp::Addon
      SERVER_ADDON_NAME = "Rails Routes"

      def activate(_global_state, _outgoing_queue)
        @server_addon_registered = false
      end

      def deactivate; end

      def name
        "Rails Routes"
      end

      def version
        VERSION
      end

      # Invoked on every definition request. The ruby-lsp-rails client is resolved lazily here
      # (not in #activate) because add-on activation order is not guaranteed, and because the
      # runner client boots asynchronously — it is a NullClient until ready.
      def create_definition_listener(response_builder, _uri, node_context, dispatcher)
        client = rails_runner_client
        return unless client

        ensure_server_addon_registered(client)

        Definition.new(client, SERVER_ADDON_NAME, response_builder, node_context, dispatcher)
      end

      private

      # Returns the ruby-lsp-rails RunnerClient, or nil if the add-on is unavailable/incompatible.
      def rails_runner_client
        ::RubyLsp::Addon.get("Ruby LSP Rails", ">= 0.4.0").rails_runner_client
      rescue ::RubyLsp::Addon::AddonNotFoundError, ::RubyLsp::Addon::IncompatibleApiError
        nil
      end

      # Registers our server add-on exactly once. register_server_addon is a no-op on NullClient,
      # so registering before the runner finishes booting would silently be lost. We therefore
      # only register once the client is connected, guarded by an idempotency flag.
      def ensure_server_addon_registered(client)
        return if @server_addon_registered
        return unless client.connected? # false for NullClient

        client.register_server_addon(File.expand_path("server_addon.rb", __dir__))
        @server_addon_registered = true
      end
    end
  end
end
