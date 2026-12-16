require "test_helper"

class SolidErrors::ErrorSearchTest < ActiveSupport::TestCase
  setup do
    @default_fingerprint = SolidErrors.fingerprint
  end

  teardown do
    SolidErrors.fingerprint = @default_fingerprint
  end

  test "matches the error's message" do
    Rails.error.report(StandardError.new("upstream failed"))
    Rails.error.report(StandardError.new("something else"))

    assert_equal ["upstream failed"], SolidErrors::Error.search("upstream").map(&:message)
  end

  test "matches an id that only an occurrence's context holds" do
    SolidErrors.fingerprint = ->(error:, attributes:) { attributes[:exception_class] }
    Rails.error.report(StandardError.new("upstream failed (req_abc123)"))
    Rails.error.report(StandardError.new("upstream failed (req_def456)"))
    Rails.error.report(ArgumentError.new("upstream failed (req_ghi789)"))

    assert_equal ["upstream failed (req_abc123)"], SolidErrors::Error.search("req_def456").map(&:message)
  end

  test "returns an error once when several of its occurrences match" do
    3.times { Rails.error.report(StandardError.new("boom"), context: {request_id: "shared"}) }

    assert_equal 1, SolidErrors::Error.search("shared").to_a.size
  end

  test "matches percent signs and underscores literally" do
    Rails.error.report(StandardError.new("disk 100% full"))
    Rails.error.report(StandardError.new("disk 1000 full"))
    Rails.error.report(StandardError.new("user_id missing"))
    Rails.error.report(StandardError.new("userXid missing"))

    assert_equal ["disk 100% full"], SolidErrors::Error.search("100%").map(&:message)
    assert_equal ["user_id missing"], SolidErrors::Error.search("user_id").map(&:message)
  end

  test "ignores case in the message and in the context" do
    Rails.error.report(StandardError.new("Upstream Failed"))
    Rails.error.report(StandardError.new("boom"), context: {request_id: "REQ_ABC"})

    assert_equal ["Upstream Failed"], SolidErrors::Error.search("upstream failed").map(&:message)
    assert_equal ["boom"], SolidErrors::Error.search("req_abc").map(&:message)
  end

  test "a backslash in the search matches itself" do
    Rails.error.report(StandardError.new("C:\\Windows! not found"))

    assert_equal ["C:\\Windows! not found"], SolidErrors::Error.search("C:\\Windows!").map(&:message)
  end
end
