# frozen_string_literal: true

module RubyLsp
  module RailsRoutes
    # When the cursor is on a *_path / *_url route helper call, asks the rails runner process to
    # resolve the named route to its controller action, and adds that action's source location as
    # a definition candidate. ruby-lsp-rails' own Definition listener still contributes the
    # routes.rb declaration to the same response builder, so both candidates coexist.
    class Definition
      include ::RubyLsp::Requests::Support::Common

      def initialize(client, server_addon_name, response_builder, node_context, dispatcher)
        @client = client
        @server_addon_name = server_addon_name
        @response_builder = response_builder
        @node_context = node_context

        dispatcher.register(self, :on_call_node_enter)
      end

      # Mirrors ruby-lsp-rails' own detection: self (or implicit) receiver, message ends with
      # _path / _url.
      def on_call_node_enter(node)
        return unless self_receiver?(node)

        message = node.message
        return unless message
        return unless message.end_with?("_path") || message.end_with?("_url")

        result = @client.delegate_request(
          server_addon_name: @server_addon_name,
          request_name: "action_location",
          name: message
        )
        return unless result && result[:location]

        @response_builder << Util.location_from_s(result[:location])
      end
    end
  end
end
