# frozen_string_literal: true

require "test_helper"

class InflectionsTest < ActionDispatch::IntegrationTest
  test "the engine eager loads in an app that declares API as an acronym" do
    assert_equal "API", "api".camelize

    assert_nothing_raised { Rails.autoloaders.main.eager_load }
  end

  test "the JSON API routes reach their controller in an app that declares API as an acronym" do
    SolidErrors.api_key = "secret"

    assert_equal "/solid_errors/api/errors", solid_errors.api_errors_path
    get solid_errors.api_errors_path, headers: {"Authorization" => "Bearer secret"}

    assert_response :success
    assert_equal({"errors" => []}, response.parsed_body)
  ensure
    SolidErrors.api_key = nil
  end
end
