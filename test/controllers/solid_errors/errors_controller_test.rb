require "test_helper"

class SolidErrors::ErrorsControllerTest < ActionDispatch::IntegrationTest
  setup do
    report_errors(2)
    @error = SolidErrors::Error.last
  end

  test "occurrence pagination links use the default page size without an items param" do
    report_errors(19)
    get solid_errors.error_path(@error)

    assert_response :success
    assert_equal [solid_errors.error_path(@error, page: 2)] * 2, pagination_hrefs
  end

  test "occurrence pagination links keep the items param" do
    get solid_errors.error_path(@error, items: 1)

    assert_response :success
    assert_equal [solid_errors.error_path(@error, items: 1, page: 2)] * 2, pagination_hrefs
  end

  test "occurrence pagination links ignore url_for options in the request params" do
    get solid_errors.error_path(@error), params: {
      items: 1,
      script_name: "javascript:alert(1)//",
      original_script_name: "javascript:alert(1)//",
      host: "evil.example",
      protocol: "https",
      port: 6666,
      anchor: "x"
    }

    assert_response :success
    assert_equal [solid_errors.error_path(@error, items: 1, page: 2)] * 2, pagination_hrefs
  end

  test "inline styles and scripts carry the content security policy nonce" do
    get solid_errors.error_path(@error)

    nonce = response.headers["Content-Security-Policy"][/style-src [^;]*'nonce-([^']+)'/, 1]
    assert nonce
    inline_tags = css_select("style, script:not([src])")
    assert_not_empty inline_tags
    inline_tags.each { |tag| assert_equal nonce, tag["nonce"], tag.to_html[0, 40] }
  end

  test "the dashboard is laid out at the width of the device" do
    get solid_errors.errors_path

    assert_select "meta[name=viewport][content='width=device-width, initial-scale=1']"
  end

  test "an occurrence reported without a backtrace still renders" do
    # Rails 7 reports exceptions that were never raised without a backtrace
    @error.occurrences.update_all(backtrace: nil)

    get solid_errors.error_path(@error)

    assert_response :success
  end

  test "the application backtrace lists only application frames and the hidden full backtrace lists them all" do
    occurrence = @error.occurrences.last
    occurrence.update!(backtrace: [
      "#{Gem.path.first}/gems/rack-3.0.0/lib/rack.rb:1:in 'call'",
      "#{Rails.root.join("config/routes.rb")}:8:in 'block in <main>'"
    ].join("\n"))

    get solid_errors.error_path(@error)

    assert_select "#backtrace-application-#{occurrence.id} summary", count: 1
    assert_select "#backtrace-application-#{occurrence.id} summary", text: /routes\.rb/
    assert_select "#backtrace-full-#{occurrence.id}[hidden] summary", count: 2
  end

  test "a backtrace without application frames offers the full trace" do
    occurrence = @error.occurrences.last
    occurrence.update!(backtrace: "#{Gem.path.first}/gems/rack-3.0.0/lib/rack.rb:1:in 'call'")

    get solid_errors.error_path(@error)

    assert_select "#backtrace-application-#{occurrence.id}", text: /No application code in backtrace/
    assert_select "#backtrace-application-#{occurrence.id} button[data-backtrace-toggle=full]"
  end

  test "the dashboard links back to the host app's root" do
    get solid_errors.errors_path

    assert_select "main a[href='/']", text: "← Back to main app"
  end

  test "the dashboard renders in apps that do not make English available" do
    available_locales, default_locale, locale = I18n.available_locales, I18n.default_locale, I18n.locale
    I18n.available_locales = [:fr]
    I18n.default_locale = I18n.locale = :fr

    get solid_errors.errors_path
    assert_response :success

    get solid_errors.error_path(@error)
    assert_response :success
  ensure
    I18n.available_locales = available_locales
    I18n.default_locale = default_locale
    I18n.locale = locale
  end

  test "the errors list renders an error last seen on a whole second" do
    # SQLite returns the latest occurrence's time as text, without a fraction when there is none
    @error.occurrences.update_all(created_at: Time.utc(2026, 1, 2, 3, 4, 5))

    get solid_errors.errors_path

    assert_response :success
    assert_select "abbr[title='2026-01-02T03:04:05+00:00']"
  end

  test "searching lists only the matching errors in the tab being viewed" do
    Rails.error.report(StandardError.new("upstream failed"), context: {request_id: "req_def456"})
    Rails.error.report(StandardError.new("resolved failure"), context: {request_id: "req_def456"})
    SolidErrors::Error.find_by(message: "resolved failure").update!(resolved_at: Time.current)

    get solid_errors.errors_path(q: "req_def456")
    assert_equal ["upstream failed"], listed_messages

    get solid_errors.errors_path(scope: :resolved, q: "req_def456")
    assert_equal ["resolved failure"], listed_messages
  end

  test "a search lists an error once however many of its occurrences match" do
    get solid_errors.errors_path(q: "OOF")

    assert_equal ["oof"], listed_messages
  end

  test "the search is kept in the search box and across the tabs" do
    get solid_errors.errors_path(q: "oof")

    assert_select "input[name=q][value=oof]"
    assert_select "nav[aria-label=Tabs] a[href='#{solid_errors.errors_path(scope: :resolved, q: "oof")}']"
  end

  test "the errors list is paginated, latest occurrence first" do
    list_errors(21)

    get solid_errors.errors_path
    assert_equal (2..21).map { |n| "error #{n}" }.reverse, listed_messages
    assert_equal [solid_errors.errors_path(page: 2, scope: :unresolved)] * 2, pagination_hrefs

    get solid_errors.errors_path(page: 2)
    assert_equal ["error 1"], listed_messages
  end

  test "errors whose latest occurrences tie are each listed on one page" do
    list_errors(4)
    SolidErrors::Occurrence.update_all(created_at: Time.current)

    pages = [1, 2].map do |page|
      get solid_errors.errors_path(page: page, items: 2)
      listed_messages
    end

    assert_equal ["error 4", "error 3", "error 2", "error 1"], pages.flatten
  end

  test "the pages count each error once and only those in the tab and search being viewed" do
    list_errors(3)
    2.times { Rails.error.report(StandardError.new("error 3")) }
    SolidErrors::Error.find_by(message: "error 1").update!(resolved_at: Time.current)

    get solid_errors.errors_path(q: "error", items: 1)

    assert_select "p", text: "1-1 of 2"
    assert_equal [solid_errors.errors_path(items: 1, page: 2, q: "error", scope: :unresolved)] * 2, pagination_hrefs
  end

  test "a list that fits on one page has no pagination" do
    get solid_errors.errors_path

    assert_select "nav[aria-label=Pages]", count: 0
  end

  test "renaming an error changes its message and nothing else" do
    patch solid_errors.error_path(@error), params: {error: {message: "upstream failed"}}

    assert_redirected_to solid_errors.error_path(@error)
    assert_equal "upstream failed", @error.reload.message
    assert_nil @error.resolved_at
  end

  test "a blank name is refused and the message is unchanged" do
    patch solid_errors.error_path(@error), params: {error: {message: " "}}

    assert_redirected_to solid_errors.error_path(@error)
    assert_equal "Message can't be blank", flash[:alert]
    assert_equal "oof", @error.reload.message
  end

  test "renaming ignores every attribute other than the message" do
    unchanged = @error.slice(:fingerprint, :exception_class, :severity)

    patch solid_errors.error_path(@error), params: {error: {message: "renamed", fingerprint: "0" * 64, exception_class: "Other", severity: "info"}}

    assert_equal "renamed", @error.reload.message
    assert_equal unchanged, @error.slice(:fingerprint, :exception_class, :severity)
  end

  test "the error page offers to rename it" do
    get solid_errors.error_path(@error)

    assert_select "form[action='#{solid_errors.error_path(@error)}'] input[name='error[message]'][value='oof']"
  end

  private

  def report_errors(count)
    count.times do
      raise StandardError, "oof"
    rescue => error
      Rails.error.report(error)
    end
  end

  # Errors "error 1" to "error count", the last one seen most recently, in place of the one from the setup
  def list_errors(count)
    SolidErrors::Error.destroy_all
    (1..count).each do |n|
      travel_to(count.minutes.ago + n.seconds + 0.5, with_usec: true) { Rails.error.report(StandardError.new("error #{n}")) }
    end
  end

  def listed_messages
    css_select("tbody pre").map { |pre| pre.text.strip }
  end

  def pagination_hrefs
    css_select("nav[aria-label=Pages] a[href]").map { |link| link["href"] }
  end
end
