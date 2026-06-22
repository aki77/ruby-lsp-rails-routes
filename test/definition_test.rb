# frozen_string_literal: true

require_relative "test_helper"

module RubyLsp
  module RailsRoutes
    class DefinitionTest < Minitest::Test
      include RubyLsp::TestHelper
      include RailsRoutesTestSupport

      def test_path_helper_adds_the_resolved_action_location
        response, = run_definition(
          "redirect_to users_path",
          "users_path",
          result: { location: "/app/controllers/users_controller.rb:4" }
        )

        assert_equal(1, response.size)
        assert_equal("file:///app/controllers/users_controller.rb", response.first.uri)
        assert_equal(3, response.first.range.start.line)
      end

      def test_url_helper_is_also_handled
        _, client = run_definition("redirect_to users_url", "users_url", result: { location: "/x.rb:1" })

        assert_equal("users_url", client.requests.first[:name])
      end

      def test_delegates_with_the_server_addon_name_and_request_name
        _, client = run_definition("redirect_to users_path", "users_path", result: { location: "/x.rb:1" })

        request = client.requests.first

        assert_equal("Rails Routes", request[:server_addon_name])
        assert_equal("action_location", request[:request_name])
      end

      def test_non_route_helper_is_ignored
        _, client = run_definition("some_helper(:foo)", "some_helper", result: { location: "/x.rb:1" })

        assert_empty(client.requests)
      end

      def test_explicit_receiver_is_ignored
        _, client = run_definition("foo.users_path", "users_path", result: { location: "/x.rb:1" })

        assert_empty(client.requests)
      end

      def test_nil_result_adds_no_candidate
        response, = run_definition("redirect_to users_path", "users_path", result: nil)

        assert_empty(response)
      end

      private

      # Runs a real textDocument/definition request over `source` with the cursor inside `marker`,
      # using a FakeClient that returns `result`. Returns [response_locations, fake_client].
      def run_definition(source, marker, result:)
        uri = Kernel.URI("file:///fake.rb")
        client = RailsRoutesTestSupport::FakeClient.new(result:)
        character = source.index(marker) + 1

        with_server(source, uri, load_addons: false) do |server, _uri|
          activate_addon(server, client)

          server.process_message(
            id: 1,
            method: "textDocument/definition",
            params: {
              textDocument: { uri: uri.to_s },
              position: { line: 0, character: }
            }
          )

          [Array(pop_result(server).response), client]
        end
      end

      # with_server does not load project addons, so activate ours manually and inject the fake
      # client in place of the real ruby-lsp-rails RunnerClient.
      def activate_addon(server, client)
        addon = Addon.new
        addon.activate(server.global_state, Thread::Queue.new)
        addon.define_singleton_method(:rails_runner_client) { client }
        RubyLsp::Addon.addons << addon
      end
    end
  end
end
