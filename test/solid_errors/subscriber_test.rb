require "test_helper"

class SolidErrors::SubscriberTest < ActiveSupport::TestCase
  CustomError = Class.new(StandardError)

  setup do
    @default_fingerprint = SolidErrors.fingerprint
    @default_ignore_if = SolidErrors.ignore_if
    @default_recorded_message = SolidErrors.recorded_message
  end

  teardown do
    SolidErrors.ignored_errors = []
    SolidErrors.fingerprint = @default_fingerprint
    SolidErrors.ignore_if = @default_ignore_if
    SolidErrors.recorded_message = @default_recorded_message
  end

  test "errors named in ignored_errors are not recorded while others are" do
    SolidErrors.ignored_errors = [CustomError.name]

    Rails.error.report(CustomError.new("ignored"))
    Rails.error.report(StandardError.new("recorded"))

    assert_equal ["StandardError"], SolidErrors::Error.pluck(:exception_class)
  end

  test "ignored_errors accepts classes as well as names" do
    SolidErrors.ignored_errors = [CustomError]

    Rails.error.report(CustomError.new("ignored"))

    assert_empty SolidErrors::Error.all
  end

  test "the built-in ignored errors still apply alongside ignored_errors" do
    SolidErrors.ignored_errors = [CustomError.name]

    Rails.error.report(ActiveRecord::RecordNotFound.new("ignored"))

    assert_empty SolidErrors::Error.all
  end

  test "ignore_if leaves an error unrecorded by the context it was reported with" do
    SolidErrors.ignore_if = ->(context:, **) { context[:confidential] }

    Rails.error.report(StandardError.new("ignored"), context: {confidential: true})
    Rails.error.report(StandardError.new("recorded"))

    assert_equal ["recorded"], SolidErrors::Error.pluck(:message)
  end

  test "ignore_if sees context set for the whole execution, and the error and everything it was reported with" do
    seen = nil
    SolidErrors.ignore_if = ->(error:, handled:, severity:, context:, source:) {
      seen = [error.message, handled, severity, context[:tenant], source]
    }

    Rails.error.set_context(tenant: "acme")
    Rails.error.report(StandardError.new("boom"), handled: false, severity: :error, source: "billing")

    assert_equal ["boom", false, :error, "acme", "billing"], seen
    assert_empty SolidErrors::Error.all
  ensure
    ActiveSupport::ExecutionContext.clear
  end

  test "ignore_if does not bring back what is ignored by class" do
    SolidErrors.ignore_if = ->(**) { false }

    Rails.error.report(ActiveRecord::RecordNotFound.new("ignored"))

    assert_empty SolidErrors::Error.all
  end

  test "ignore_if can leave errors unrecorded by severity" do
    SolidErrors.ignore_if = ->(severity:, **) { severity == :info }

    Rails.error.report(StandardError.new("ignored"), severity: :info)
    Rails.error.report(StandardError.new("recorded"), severity: :warning)

    assert_equal ["recorded"], SolidErrors::Error.pluck(:message)
  end

  test "an error raised with an empty message is recorded under its class name" do
    Rails.error.report(ArgumentError.new(""))
    Rails.error.report(ArgumentError.new(" \n"))

    error = SolidErrors::Error.sole
    assert_equal "ArgumentError", error.message
    assert_equal 2, error.occurrences.count
  end

  test "an error is recorded when its message or context has bytes that are not valid UTF-8" do
    Rails.error.report(StandardError.new("caf\u00e9 \xff"), context: {line: "name;\xff"})
    Rails.error.report(StandardError.new("caf\u00e9 \xfe".b))
    Rails.error.report(StandardError.new("caf\u00e9".encode("ISO-8859-1")))

    assert_equal ["caf\u00e9 \ufffd", "caf\u00e9"], SolidErrors::Error.order(:id).pluck(:message)
    assert_equal "name;\ufffd", SolidErrors::Occurrence.first.context["line"]
  end

  test "a recorded_message proc keeps the exception's own message out of the error and its occurrence" do
    SolidErrors.recorded_message = ->(error:, context:, **) { context[:confidential] ? "Message withheld" : error.message }

    Rails.error.report(StandardError.new("Jane Doe is invalid"), context: {confidential: true})
    Rails.error.report(StandardError.new("plain failure"))

    assert_equal ["Message withheld", "plain failure"], SolidErrors::Error.order(:id).pluck(:message)
    assert_equal ["Message withheld", "plain failure"], SolidErrors::Occurrence.order(:id).map { |occurrence| occurrence.context["message"] }
    assert_no_match(/Jane Doe/, (SolidErrors::Error.all + SolidErrors::Occurrence.all).map(&:attributes).to_s)
  end

  test "the recorded_message proc sees the error and everything it was reported with" do
    seen = nil
    SolidErrors.recorded_message = ->(error:, handled:, severity:, context:, source:) {
      seen = [error.message, handled, severity, context[:tenant], source]
      "recorded"
    }

    Rails.error.report(StandardError.new("boom"), handled: false, severity: :error, context: {tenant: "acme"}, source: "billing")

    assert_equal ["boom", false, :error, "acme", "billing"], seen
  end

  test "the default fingerprint groups by the recorded message, and a fingerprint proc still gets the exception" do
    SolidErrors.recorded_message = ->(**) { "Message withheld" }
    2.times { |n| Rails.error.report(StandardError.new("failure #{n}")) }

    assert_equal 2, SolidErrors::Error.sole.occurrences.count

    SolidErrors.fingerprint = ->(error:, attributes:) { error.message }
    2.times { |n| Rails.error.report(StandardError.new("failure #{n}")) }

    assert_equal 3, SolidErrors::Error.count
  end

  test "the recorded_message proc is not called for an error that is ignored" do
    called = false
    SolidErrors.recorded_message = ->(error:, **) {
      called = true
      error.message
    }
    SolidErrors.ignore_if = ->(**) { true }

    Rails.error.report(StandardError.new("ignored"))

    assert_not called
  end

  test "an error whose recorded_message is blank or nil is recorded under its class name" do
    SolidErrors.recorded_message = ->(error:, **) { error.is_a?(ArgumentError) ? "" : nil }

    Rails.error.report(ArgumentError.new("Jane Doe is invalid"))
    Rails.error.report(KeyError.new("Jane Doe is missing"))

    assert_equal ["ArgumentError", "KeyError"], SolidErrors::Error.order(:id).pluck(:message)
    assert_no_match(/Jane Doe/, (SolidErrors::Error.all + SolidErrors::Occurrence.all).map(&:attributes).to_s)
  end

  test "an error is still recorded when the ignore_if proc raises" do
    SolidErrors.ignore_if = ->(context:, **) { context[:user].confidential? }

    Rails.error.report(StandardError.new("boom"))

    assert_equal ["boom"], SolidErrors::Error.pluck(:message)
  end

  test "an error is recorded under its class name when the recorded_message proc raises" do
    SolidErrors.recorded_message = ->(context:, **) { context[:user].confidential? ? "Message withheld" : nil }

    Rails.error.report(ArgumentError.new("Jane Doe is invalid"))

    assert_equal ["ArgumentError"], SolidErrors::Error.pluck(:message)
    assert_equal 1, SolidErrors::Occurrence.count
    assert_no_match(/Jane Doe/, (SolidErrors::Error.all + SolidErrors::Occurrence.all).map(&:attributes).to_s)
  end

  test "the default fingerprint is the one earlier versions computed, so upgrading regroups nothing" do
    Rails.error.report(StandardError.new("boom"), severity: :error, source: "application.job")

    expected = Digest::SHA256.hexdigest(["StandardError", "boom", "error", "application.job"].join)
    assert_equal expected, SolidErrors::Error.sole.fingerprint
  end

  test "a fingerprint proc groups messages that differ only in an id, and keeps each message as reported" do
    SolidErrors.fingerprint = ->(error:, attributes:) {
      attributes.merge(message: attributes[:message].gsub(/\breq_\w+/, "req_*")).values.join
    }

    Rails.error.report(StandardError.new("upstream failed (req_abc123)"))
    Rails.error.report(StandardError.new("upstream failed (req_def456)"))
    Rails.error.report(StandardError.new("something else failed (req_abc123)"))

    errors = SolidErrors::Error.order(:id).map { |error| [error.message, error.occurrences.count] }
    assert_equal [["upstream failed (req_abc123)", 2], ["something else failed (req_abc123)", 1]], errors
  end

  test "each occurrence keeps the message it was raised with, which a grouped error does not" do
    SolidErrors.fingerprint = ->(error:, attributes:) {
      attributes.merge(message: attributes[:message].gsub(/\breq_\w+/, "req_*")).values.join
    }

    Rails.error.report(StandardError.new("upstream failed (req_abc123)"))
    Rails.error.report(StandardError.new("upstream failed (req_def456)"))

    messages = SolidErrors::Error.sole.occurrences.order(:id).map { |occurrence| occurrence.context["message"] }
    assert_equal ["upstream failed (req_abc123)", "upstream failed (req_def456)"], messages
  end

  test "an occurrence records its message whether or not anything is grouped" do
    Rails.error.report(StandardError.new("plain failure"))

    assert_equal "plain failure", SolidErrors::Occurrence.sole.context["message"]
  end

  test "a message the app put in the context is the one kept" do
    Rails.error.report(StandardError.new("raised"), context: {message: "the app said"})

    assert_equal "the app said", SolidErrors::Occurrence.sole.context["message"]
  end

  test "a message with a string key in the context is the one kept" do
    Rails.error.report(StandardError.new("raised"), context: {"message" => "the app said"})

    assert_equal "the app said", SolidErrors::Occurrence.sole.context["message"]
  end

  test "later symbol and string keys win at every level of the context" do
    context = {:job_id => 1, "job_id" => 2, :params => {"id" => 1, :id => 2}}

    Rails.error.report(StandardError.new("raised"), context: context)

    occurrence_context = SolidErrors::Occurrence.sole.context
    assert_equal 2, occurrence_context["job_id"]
    assert_equal 2, occurrence_context["params"]["id"]
  end

  test "the fingerprint proc is given the exception" do
    SolidErrors.fingerprint = ->(error:, attributes:) { error.class.name }

    Rails.error.report(CustomError.new("one"))
    Rails.error.report(CustomError.new("two"))

    assert_equal 2, SolidErrors::Error.sole.occurrences.count
  end

  test "a renamed error keeps the occurrences of the exception it was reported for" do
    Rails.error.report(StandardError.new("upstream failed (req_abc123)"))
    SolidErrors::Error.sole.update!(message: "upstream failed")

    Rails.error.report(StandardError.new("upstream failed (req_abc123)"))

    assert_equal "upstream failed", SolidErrors::Error.sole.message
    assert_equal 2, SolidErrors::Error.sole.occurrences.count
  end

  test "a renamed error keeps the occurrences its fingerprint proc groups into it" do
    SolidErrors.fingerprint = ->(error:, attributes:) {
      attributes.merge(message: attributes[:message].gsub(/\breq_\w+/, "req_*")).values.join
    }
    Rails.error.report(StandardError.new("upstream failed (req_abc123)"))
    SolidErrors::Error.sole.update!(message: "upstream failed")

    Rails.error.report(StandardError.new("upstream failed (req_def456)"))

    messages = SolidErrors::Error.sole.occurrences.order(:id).map { |occurrence| occurrence.context["message"] }
    assert_equal "upstream failed", SolidErrors::Error.sole.message
    assert_equal ["upstream failed (req_abc123)", "upstream failed (req_def456)"], messages
  end
end
