# frozen_string_literal: true

require "minitest/autorun"
require "ruby_lsp/internal"
require "ruby_lsp/test_helper"

require_relative "../lib/ruby_lsp/ruby_lsp_rails_routes/version"
require_relative "../lib/ruby_lsp/ruby_lsp_rails_routes/util"
require_relative "../lib/ruby_lsp/ruby_lsp_rails_routes/definition"
require_relative "../lib/ruby_lsp/ruby_lsp_rails_routes/addon"

module RailsRoutesTestSupport
  # Addons registered manually within a test leak into the next test because with_server
  # (load_addons: false) does not clear them. Clear the list around every test.
  def setup
    super
    RubyLsp::Addon.addons.clear
  end

  def teardown
    RubyLsp::Addon.addons.clear
    super
  end

  # A stand-in for the ruby-lsp-rails RunnerClient. Records the delegate_request calls and returns
  # a canned result, so the LSP-side listener can be tested without a rails runner process.
  class FakeClient
    attr_reader :requests

    def initialize(result:, connected: true)
      @result = result
      @connected = connected
      @requests = []
    end

    def connected?
      @connected
    end

    def register_server_addon(path)
      @registered_path = path
    end

    attr_reader :registered_path

    def delegate_request(server_addon_name:, request_name:, **params)
      @requests << { server_addon_name:, request_name:, **params }
      @result
    end
  end
end
