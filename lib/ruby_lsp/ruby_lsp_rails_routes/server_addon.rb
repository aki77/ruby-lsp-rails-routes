# frozen_string_literal: true

# This file is loaded inside the rails runner process via RunnerClient#register_server_addon.
# The base class RubyLsp::Rails::ServerAddon only exists in that process, so this file must never
# be required from the LSP process (do not require_relative it from addon.rb).
module RubyLsp
  module RailsRoutes
    # Runs inside the rails runner process. Resolves a named route to its controller action's
    # source location by inspecting the application's routes, and returns it to the LSP process.
    class ServerAddon < ::RubyLsp::Rails::ServerAddon
      def name
        "Rails Routes"
      end

      def execute(request, params)
        case request
        when "action_location"
          send_result(action_location(params[:name]))
        end
      end

      private

      # Resolves a route helper name (e.g. "users_path") to its controller action's source
      # location, returned as { location: "file:line" }. Returns nil when the route does not map
      # to a resolvable controller action. Mirrors ruby-lsp-rails Server#route_location for the
      # route lookup, then continues on to the action method's source_location.
      # rubocop:disable Metrics/AbcSize, Metrics/CyclomaticComplexity
      def action_location(name)
        # Rails 8 does not populate named_routes until the routes are loaded.
        ::Rails.application.reload_routes_unless_loaded if ::Rails.application.respond_to?(:reload_routes_unless_loaded)

        match_data = name.match(/^(.+)(_path|_url)$/)
        return unless match_data

        route = ::Rails.application.routes.named_routes.get(match_data[1])
        return unless route

        controller = route.defaults[:controller]
        action = route.defaults[:action]
        return unless controller && action

        # camelize also converts a namespaced controller ("members/x") into "Members::X".
        controller_class = "#{controller}_controller".camelize.constantize
        # MVP assumes the action has an explicit `def` in the controller. instance_method may
        # resolve to an inherited method; refining this is deferred to a later phase.
        source_location = controller_class.instance_method(action).source_location
        return unless source_location

        file, line = source_location
        { location: "#{file}:#{line}" }
      rescue NameError
        nil
      end
      # rubocop:enable Metrics/AbcSize, Metrics/CyclomaticComplexity
    end
  end
end
