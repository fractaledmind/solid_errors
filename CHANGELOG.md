## [Unreleased]

- Record occurrences whose context contains symbol and string keys with the same name.

## [0.12.0] - 2026-12-22

- Fix the JSON API breaking boot in apps that declare `API` as an inflection acronym ([@namolnad](https://github.com/fractaledmind/solid_errors/pull/139))
- Add `recorded_message` to choose the message recorded for an error, for apps whose exceptions quote user content ([@yshmarov](https://github.com/fractaledmind/solid_errors/pull/130))
- Paginate the errors list, 20 to a page. An app that overrides `errors/index.html.erb` shows only the first 20 until it renders `solid_errors/shared/pages` ([@yshmarov](https://github.com/fractaledmind/solid_errors/pull/133))
- Restyle the dashboard with about 100 lines of plain CSS in place of Tailwind, and fit it to any screen. See `UPGRADE.md` if your app overrides the views ([@yshmarov](https://github.com/fractaledmind/solid_errors/pull/137))
- Record an error when an `ignore_if` or `recorded_message` proc raises, which before lost it ([@fractaledmind](https://github.com/fractaledmind/solid_errors/pull/138))
- Record errors whose message is empty, under their class name, or holds bytes that aren't valid UTF-8, which before were lost ([@yshmarov](https://github.com/fractaledmind/solid_errors/pull/131))
- Fix the errors list raising on SQLite when an error was last seen on a whole second ([@yshmarov](https://github.com/fractaledmind/solid_errors/pull/135))

## [0.11.0] - 2026-12-16

- Add a form on the error page to rename an error, which changes the name the dashboard and emails use, not how its occurrences are grouped ([@namolnad](https://github.com/fractaledmind/solid_errors/pull/126))
- Add a search to the errors list that matches each error's message and its occurrences' context, within the tab being viewed ([@namolnad](https://github.com/fractaledmind/solid_errors/pull/127))
- Add `ignore_if` to leave an error unrecorded by what it was reported with, such as its context or severity, not only its class ([@yshmarov](https://github.com/fractaledmind/solid_errors/pull/128))

## [0.10.0] - 2026-12-12

- Add `fingerprint` to choose what an error is grouped by, and record the message each occurrence was raised with in its context ([@namolnad](https://github.com/fractaledmind/solid_errors/pull/121))
- Add a JSON API to list, read, resolve and delete errors, off until `api_key` is set ([@marostr](https://github.com/fractaledmind/solid_errors/pull/125))
- Fix the error page raising on `items=0` and offsetting below the first occurrence on `page=0` ([@marostr](https://github.com/fractaledmind/solid_errors/pull/125))
- Build the error markdown in a mutable string, so Ruby 3.4 and later no longer warn that a literal string will be frozen ([@pigoz](https://github.com/fractaledmind/solid_errors/pull/123))

## [0.9.1] - 2026-10-19

- Record request params and job arguments only when `record_params` or `record_arguments` is set. 0.9.0 recorded and emailed them for every occurrence, filtered only by `filter_parameters`, which misses positional arguments, mail delivery jobs and webhook payloads. If that matters for your app, review occurrences recorded under 0.9.0 ([@fractaledmind](https://github.com/fractaledmind/solid_errors/pull/120))
- Fix the error page raising when an error has no occurrences ([@dchacke](https://github.com/fractaledmind/solid_errors/pull/119))
- Add a dark mode to the dashboard that follows the operating system ([@dchacke](https://github.com/fractaledmind/solid_errors/pull/118))

## [0.9.0] - 2026-10-16

- Record the controller action and filtered params, or the job and its filtered arguments, with each occurrence, and store records in the context as GlobalIDs ([@fractaledmind](https://github.com/fractaledmind/solid_errors/pull/115))
- Add `SolidErrors.migrated?` to check the errors database schema in your test suite ([@fractaledmind](https://github.com/fractaledmind/solid_errors/pull/113))
- Say in the error email subject when a resolved error was reopened, and add `email_subject` to build the subject yourself, including for error emails an app sends for its own events ([@namolnad](https://github.com/fractaledmind/solid_errors/pull/109))
- Leave the dashboard stylesheet out of the error email ([@namolnad](https://github.com/fractaledmind/solid_errors/pull/110))
- Read the documented `SOLIDERRORS_SEND_EMAILS`, `SOLIDERRORS_EMAIL_FROM`, `SOLIDERRORS_EMAIL_TO` and `SOLIDERRORS_EMAIL_SUBJECT_PREFIX` environment variables ([@fractaledmind](https://github.com/fractaledmind/solid_errors/pull/114))
- Fix `url_helper_name` and `url_options` being ignored when configured ([@namolnad](https://github.com/fractaledmind/solid_errors/pull/108))
- Render the dashboard in apps that don't make the `:en` locale available ([@fractaledmind](https://github.com/fractaledmind/solid_errors/pull/111))
- Document the setup mistakes behind "Could not find table 'solid_errors'" ([@fractaledmind](https://github.com/fractaledmind/solid_errors/pull/112))

## [0.8.0] - 2026-10-13

- Add `enabled` to turn off error tracking in an environment, such as test ([@kulturbande](https://github.com/fractaledmind/solid_errors/pull/96))
- Add `ignored_errors` to extend the built-in list of errors that are never recorded ([@multiscan](https://github.com/fractaledmind/solid_errors/pull/98))
- Add `email_every_occurrence = false` to email only new errors and resolved errors that occur again ([@fractaledmind](https://github.com/fractaledmind/solid_errors/pull/105))
- Publish `error_created`, `error_reopened`, `error_resolved` and `occurrence_created` Active Support notifications ([@fractaledmind](https://github.com/fractaledmind/solid_errors/pull/107))
- Add a "Copy Markdown" button to the error page ([@bvalentino](https://github.com/fractaledmind/solid_errors/pull/97))
- Toggle between the application and full backtrace ([@namolnad](https://github.com/fractaledmind/solid_errors/pull/95))
- Redesign the error email for email clients and link it to the occurrence ([@namolnad](https://github.com/fractaledmind/solid_errors/pull/94))
- Link back to the host app from the dashboard ([@BarnabeD](https://github.com/fractaledmind/solid_errors/pull/83))
- Document using Solid Errors in apps with `schema_format = :sql` ([@fractaledmind](https://github.com/fractaledmind/solid_errors/pull/106))

## [0.7.1] - 2026-10-13

- Fix pagination links taking URL options such as `host` and `script_name` from request params ([@bruno-costanzo](https://github.com/fractaledmind/solid_errors/pull/99))
- Add the CSP nonce to the inline style tag ([@armandmgt](https://github.com/fractaledmind/solid_errors/pull/92))
- Stop the email loop when error email delivery fails ([@fractaledmind](https://github.com/fractaledmind/solid_errors/pull/104))
- Store occurrence context as JSON on MariaDB ([@fractaledmind](https://github.com/fractaledmind/solid_errors/pull/101))
- Render occurrences reported without a backtrace ([@fractaledmind](https://github.com/fractaledmind/solid_errors/pull/103))
- Require Rails >= 7.1 and Ruby >= 3.2, and test every supported combination ([@fractaledmind](https://github.com/fractaledmind/solid_errors/pull/100))

## [0.7.0] - 2025-06-11

- support ruby 3.4.0 style backtrace string ([@kuboon](https://github.com/fractaledmind/solid_errors/pull/74))
- Remove ActionMailer as a dependency ([@coorasse](https://github.com/fractaledmind/solid_errors/pull/77))
- Fix console uninitialized constant Rails error ([@ron-shinall](https://github.com/fractaledmind/solid_errors/pull/72))
- Update documentation to show how to add additional information to the context ([@francescob](https://github.com/fractaledmind/solid_errors/pull/71))
- Introduce base_controller_class config option ([@ron-shinall](https://github.com/fractaledmind/solid_errors/pull/67))
- Introducing destroy_after config property to clear resolved errors ([@ron-shinall](https://github.com/fractaledmind/solid_errors/pull/79))
- configuration for a subject prefix for email ([@francescob](https://github.com/fractaledmind/solid_errors/pull/66))
- fix some small typos ([@defkode](https://github.com/fractaledmind/solid_errors/pull/64))

## [0.6.1] - 2024-09-19

- Fix the install generator by putting the schema in the db/ directory ([@fractaledmind](https://github.com/fractaledmind/solid_errors/pull/62))

## [0.6.0] - 2024-09-09

- Slim down installer and have it use a final schema instead of migrations ([@fractaledmind](https://github.com/fractaledmind/solid_errors/pull/60))
- Fix rails 8 warning: "Drawing a route with a hash key name is deprecated" ([@dorianmariecom](https://github.com/fractaledmind/solid_errors/pull/59))

## [0.5.0] - 2024-08-22

- introduce ability to view resolved errors and delete them ([@acoffman](https://github.com/fractaledmind/solid_errors/pull/56))
- loosen Rails dependency constraints to allow for Rails 8 ([@dorianmariecom](https://github.com/fractaledmind/solid_errors/pull/58))
- update README.md with rails error reporting example ([@stillhart](https://github.com/fractaledmind/solid_errors/pull/57))

## [0.4.3] - 2024-06-21

- fix `SolidErrors.send_emails?` that always returns true ([@defkode](https://github.com/fractaledmind/solid_errors/pull/46))
- Highlight source line ([@Bhacaz](https://github.com/fractaledmind/solid_errors/pull/47))
- Latest occurrences first ([@Bhacaz](https://github.com/fractaledmind/solid_errors/pull/48))
- Fix partial not being found with different inflector [@emilioeduardob](https://github.com/fractaledmind/solid_errors/pull/50)

## [0.4.2] - 2024-04-10

- Fix bug in error page when using Postgres ([@mintuhouse](https://github.com/fractaledmind/solid_errors/pull/43))

## [0.4.1] - 2024-04-09

- Ensure only first occurrence is open on error page ([@fractaledmind](https://github.com/fractaledmind/solid_errors/pull/42))

## [0.4.0] - 2024-04-09

- Add email notifications ([@fractaledmind](https://github.com/fractaledmind/solid_errors/pull/3))
- Add `fingerprint` column to `SolidErrors::Error` model ([@fractaledmind](https://github.com/fractaledmind/solid_errors/pull/10))
  - read more about the upgrade process in the [UPGRADE.md](./UPGRADE.md) file
- Paginate error occurrences ([@fractaledmind](https://github.com/fractaledmind/solid_errors/pull/39))
- Ensure footer sticks to bottom of page ([@fractaledmind](https://github.com/fractaledmind/solid_errors/pull/40))
- Fix `errors/index` view ([@dorianmariecom](https://github.com/fractaledmind/solid_errors/pull/25))
- Fix `occurrences/_occurrence` partial ([@fractaledmind](https://github.com/fractaledmind/solid_errors/pull/28))
- Add documentation on ejecting views ([@dorianmariecom](https://github.com/fractaledmind/solid_errors/pull/30))
- Only declare necessary Rails sub-systems as dependencies ([@everton](https://github.com/fractaledmind/solid_errors/pull/35))
- Force :en locale inside ErrorsController to avoid missing translations ([@everton](https://github.com/fractaledmind/solid_errors/pull/36))
- Avoid triggering N+1 on index page ([luizkowalski](https://github.com/fractaledmind/solid_errors/pull/38))

## [0.3.5] - 2024-02-06

- Fix issue with `gsub!` on a frozen string ([@joelmoss](https://github.com/fractaledmind/solid_errors/pull/9))

## [0.3.4] - 2024-01-29

- Ensure that setting username/password with Ruby triggers the basic authentication

## [0.3.3] - 2024-01-28

- Properly fix the setup issues
- Add the needed locale file

## [0.3.2] - 2024-01-28

- Fix belongs_to reference in Occurrence model

## [0.3.1] - 2024-01-28

- Fix incorrect table reference name and long index name in the migration template

## [0.3.0] - 2024-01-28

- Proper release with full coherent functionality and documentation

## [0.2.0] - 2024-01-14

- Initial release

## [0.1.0] - 2024-01-14

- Reserve gem name
