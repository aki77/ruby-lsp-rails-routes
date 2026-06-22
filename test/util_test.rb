# frozen_string_literal: true

require_relative "test_helper"

module RubyLsp
  module RailsRoutes
    class UtilTest < Minitest::Test
      def test_location_from_s_converts_one_based_line_to_zero_based
        location = Util.location_from_s("/app/controllers/observations_controller.rb:6")

        assert_equal("file:///app/controllers/observations_controller.rb", location.uri)
        assert_equal(5, location.range.start.line)
        assert_equal(5, location.range.end.line)
      end

      def test_location_from_s_keeps_windows_drive_letter
        location = Util.location_from_s("C:/app/foo.rb:42")

        assert_equal(URI::Generic.from_path(path: "C:/app/foo.rb").to_s, location.uri)
        assert_equal(41, location.range.start.line)
      end

      def test_location_from_s_falls_back_to_line_zero_without_a_line_number
        location = Util.location_from_s("/app/foo.rb")

        assert_equal(0, location.range.start.line)
      end
    end
  end
end
