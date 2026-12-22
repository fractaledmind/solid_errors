# Solid Errors

<p>
  <a href="https://rubygems.org/gems/solid_errors">
    <img alt="GEM Version" src="https://img.shields.io/gem/v/solid_errors?color=168AFE&include_prereleases&logo=ruby&logoColor=FE1616">
  </a>
  <a href="https://rubygems.org/gems/solid_errors">
    <img alt="GEM Downloads" src="https://img.shields.io/gem/dt/solid_errors?color=168AFE&logo=ruby&logoColor=FE1616">
  </a>
  <a href="https://github.com/testdouble/standard">
    <img alt="Ruby Style" src="https://img.shields.io/badge/style-standard-168AFE?logo=ruby&logoColor=FE1616" />
  </a>
  <a href="https://github.com/fractaledmind/solid_errors/actions/workflows/main.yml">
    <img alt="Tests" src="https://github.com/fractaledmind/solid_errors/actions/workflows/main.yml/badge.svg" />
  </a>
  <a href="https://github.com/sponsors/fractaledmind">
    <img alt="Sponsors" src="https://img.shields.io/github/sponsors/fractaledmind?color=eb4aaa&logo=GitHub%20Sponsors" />
  </a>
  <a href="https://ruby.social/@fractaledmind">
    <img alt="Ruby.Social Follow" src="https://img.shields.io/mastodon/follow/109291299520066427?domain=https%3A%2F%2Fruby.social&label=%40fractaledmind&style=social">
  </a>
  <a href="https://twitter.com/fractaledmind">
    <img alt="Twitter Follow" src="https://img.shields.io/twitter/url?label=%40fractaledmind&style=social&url=https%3A%2F%2Ftwitter.com%2Ffractaledmind">
  </a>
</p>

Solid Errors is a DB-based, app-internal exception tracker for Rails applications, designed with simplicity and performance in mind. It uses the new [Rails error reporting API](https://guides.rubyonrails.org/error_reporting.html) to store uncaught exceptions in the database, and provides a simple UI for viewing and managing exceptions.


## Installation

Install the gem and add to the application's Gemfile by executing:
```bash
$ bundle add solid_errors
```

If bundler is not being used to manage dependencies, install the gem by executing:
```bash
$ gem install solid_errors
```

After installing the gem, run the installer:
```bash
$ rails generate solid_errors:install
```

This will create the `db/errors_schema.rb` file.

You will then have to add the configuration for the errors database in `config/database.yml`. If you're using sqlite, it'll look something like this:

```yaml
production:
  primary:
    <<: *default
    database: storage/production.sqlite3
  errors:
    <<: *default
    database: storage/production_errors.sqlite3
    migrations_paths: db/errors_migrate
```

...or if you're using MySQL/PostgreSQL/Trilogy:

```yaml
production:
  primary: &primary_production
    <<: *default
    database: app_production
    username: app
    password: <%= ENV["APP_DATABASE_PASSWORD"] %>
  errors:
    <<: *primary_production
    database: app_production_errors
    migrations_paths: db/errors_migrate
```

> [!NOTE]
> Calling `bin/rails generate solid_errors:install` will automatically add `config.solid_errors.connects_to = { database: { writing: :errors } }` to `config/environments/production.rb`, so no additional configuration is needed there (although you must make sure that you use the `errors` name in `database.yml` for this to match!). But if you want to use Solid Errors in a different environment (like staging or even development), you'll have to manually add that `config.solid_errors.connects_to` line to the respective environment file. And, as always, make sure that the name you're using for the database in `config/database.yml` matches the name you use in `config.solid_errors.connects_to`.

Then run `db:prepare` in production to ensure the database is created and the schema is loaded.

> [!WARNING]
> Use `db:prepare`, not `db:create` followed by `db:migrate`. Solid Errors ships a schema rather than migrations, so `db:migrate` leaves the errors database empty and then dumps that empty schema over `db/errors_schema.rb`. If that has happened, copy the schema back from [the install template](lib/generators/solid_errors/install/templates/db/errors_schema.rb) and run `db:prepare` again.

Then mount the engine in your `config/routes.rb` file:
```ruby
authenticate :user, -> (user) { user.admin? } do
  mount SolidErrors::Engine, at: "/solid_errors"
end
```

> [!NOTE]
> Be sure to [secure the dashboard](#authentication) in production.

## Usage

All exceptions are recorded automatically. No additional code required.

You can add default additional information to the context of the error by adding this line to your application controller:
```ruby
before_action { Rails.error.set_context(request_url: request.original_url, params: params, session: session.inspect) }
```
The additional context information will be automatically displayed on the occurence details page.

The search box on the errors list finds the errors in the tab you are viewing whose message, or any of whose occurrences' context, contains the text, ignoring case. So an id that only one occurrence recorded, such as a request id in its `message`, finds the error it was grouped into.

Please consult the [official guides](https://guides.rubyonrails.org/error_reporting.html) for an introduction to the error reporting API.

There are intentionally few features; you can view and resolve errors. That’s it. The goal is to provide a simple, lightweight, and performant solution for tracking exceptions in your Rails application. If you need more features, you should probably use a 3rd party service like [Honeybadger](https://www.honeybadger.io/), whose MIT-licensed [Ruby agent gem](https://github.com/honeybadger-io/honeybadger-ruby) provided a couple of critical pieces of code for this project.

### Manually reporting an Error

Errors can be added to Solid Errors via the [Rails error reporter](https://guides.rubyonrails.org/error_reporting.html).

There are [three ways](https://guides.rubyonrails.org/error_reporting.html#using-the-error-reporter) you can use the error reporter:

`Rails.error.handle` will report any error raised within the block. It will then swallow the error, and the rest of your code outside the block will continue as normal.

```ruby
result = Rails.error.handle do
  1 + '1' # raises TypeError
end
result # => nil
1 + 1 # This will be executed
```

`Rails.error.record` will report errors to all registered subscribers and then re-raise the error, meaning that the rest of your code won't execute.

```ruby
Rails.error.record do
  1 + '1' # raises TypeError
end
1 + 1 # This won't be executed
```

You can also manually report errors by calling `Rails.error.report`:

```ruby
begin
  # code
rescue StandardError => e
  Rails.error.report(e)
end
```

All 3 reporting APIs (`#handle`, `#record`, and `#report`) support the following options, which are then passed along to all registered subscribers:

* `handled`: a Boolean to indicate if the error was handled. This is set to `true` by default. `#record` sets this to `false`.
* `severity`: a Symbol describing the severity of the error. Expected values are: `:error`, `:warning`, and `:info`. `#handle` sets this to `:warning`, while `#record` sets it to `:error`.
* `context`: a Hash to provide more context about the error, like request or user details
* `source`: a String about the source of the error. The default source is `"application"`. Errors reported by internal libraries may set other sources; the Redis cache library may use "redis_cache_store.active_support", for instance. Your subscriber can use the source to ignore errors you aren't interested in.

```ruby
Rails.error.handle(context: { user_id: user.id }, severity: :info) do
  # ...
end
```


### What each occurrence records

Every occurrence stores the backtrace, the message it was raised with (as `message` in its context) and the error's context. Rails adds the current request or job to that context, and Solid Errors records which one it was: the controller action (`UsersController#show`), or the job's class, id and queue.

Request params and job arguments are not recorded unless you opt in, because they often carry user content that `config.filter_parameters` can't catch: it matches keys, so positional job arguments, mail delivery jobs (the mail's recipients and body) and webhook payloads would be stored and emailed as they are.

```ruby
config.solid_errors.record_params = true    # the request's params, with filter_parameters applied
config.solid_errors.record_arguments = true # the job's arguments, with filter_parameters applied
```

Context you set yourself takes precedence. For example, `Rails.error.set_context(params: ...)` in a `before_action` replaces the recorded params.

Any Active Record object in the context is stored as its [GlobalID](https://github.com/rails/globalid) (`gid://my-app/User/1`), so you can tell which record was involved. Add your own context with `Rails.error.set_context(...)` or the `context:` option shown above.

Errors raised in background jobs reach Solid Errors when your job backend runs jobs inside the Rails executor, as Solid Queue, Sidekiq and GoodJob do. You don't need any extra setup for this.

#### Keeping user content out of messages

An exception's message can quote what a user entered. A failed `NOT NULL` constraint on PostgreSQL, for example, includes the failing row. Set `recorded_message` to record something else:

```ruby
config.solid_errors.recorded_message = ->(error:, context:, **) {
  context[:confidential] ? "Message withheld" : error.message
}
```

It is called with the exception and what it was reported with: `handled`, `severity`, `context` and `source`. Take the keywords you use and `**` for the rest, so the proc keeps working if more are added. If it returns `nil` or blank text, the error is recorded under its class name, as for an exception raised without a message.

What it returns is stored with the error and the occurrence, and is what emails and the default `fingerprint` use. With one fixed text, errors of the same class, severity and source are therefore grouped into one. Include something that tells them apart, such as the line that raised them, or set your own `fingerprint`, which still receives the original exception. The backtrace and the rest of the context are recorded as before. If the proc raises, the error is recorded under its class name and what it raised is logged.

### Configuration

You can configure Solid Errors via the Rails configuration object, under the `solid_errors` key. Currently, the following configuration options are available:

* `enabled` - Enable or disable error tracking. Defaults to `true`. See [Disabling error tracking](#disabling-error-tracking) for more information.
* `connects_to` - The database configuration to use for the Solid Errors database. See [Database Configuration](#database-configuration) for more information.
* `username` - The username to use for HTTP authentication. See [Authentication](#authentication) for more information.
* `password` - The password to use for HTTP authentication. See [Authentication](#authentication) for more information.
* `api_key` - The key for the JSON API, which is off until it is set. See [JSON API](#json-api) for more information.
* `sends_email` - Whether or not to send emails when an error occurs. See [Email notifications](#email-notifications) for more information.
* `email_from` - The email address to send a notification from. See [Email notifications](#email-notifications) for more information.
* `email_to` - The email address(es) to send a notification to. See [Email notifications](#email-notifications) for more information.
* `email_every_occurrence` - Whether to email every occurrence (the default), or only new errors and resolved errors that occur again. See [Email notifications](#email-notifications) for more information.
* `email_subject_prefix` - Prefix added to the subject line for email notifications. See [Email notifications](#email-notifications) for more information.
* `email_subject` - A proc that builds the subject line for email notifications. See [Email notifications](#email-notifications) for more information.
* `base_controller_class` - Specify a different controller as the base class for the Solid Errors controller. See [Authentication](#authentication) for more information.
* `destroy_after` - If set, Solid Errors will periodically destroy resolved records that are older than the value specified. See [Automatically destroying old records](#automatically-destroying-old-records) for more information.
* `record_params` / `record_arguments` - Whether to record request params and job arguments with each occurrence. Both default to `false`. See [What each occurrence records](#what-each-occurrence-records).
* `ignored_errors` - Error classes, or their names, to never record, in addition to the built-in list in `SolidErrors::Subscriber::IGNORED_ERRORS`. For example, `config.solid_errors.ignored_errors = ["ActiveStorage::FileNotFoundError"]`.
* `ignore_if` - A proc that returns whether to leave an error unrecorded, for when its class isn't enough to tell. It is called with the exception and what it was reported with: `handled`, `severity`, `context` and `source`. Take the keywords you use and `**` for the rest, so the proc keeps working if more are added. For example, `config.solid_errors.ignore_if = ->(context:, **) { context[:confidential] }` never records what your app reports with `Rails.error.set_context(confidential: true)`. If the proc raises, the error is recorded and what it raised is logged.
* `recorded_message` - A proc that returns the message to record for an error, in place of the exception's own. See [Keeping user content out of messages](#keeping-user-content-out-of-messages) for more information.
* `fingerprint` - A proc that returns what an error is grouped by. See [Grouping occurrences into errors](#grouping-occurrences-into-errors) for more information.

#### Grouping occurrences into errors

Occurrences are grouped into one error when their exception class, message, severity and source are all the same. When a message carries something that changes every time, such as a request id, each occurrence becomes an error of its own, and one outage shows up as hundreds of errors with one occurrence each.

To group them, set `fingerprint` to a proc. It is called with the exception and the attributes stored for it (`exception_class`, `message`, `severity` and `source`), and the occurrences whose procs return the same string are one error:

```ruby
config.solid_errors.fingerprint = ->(error:, attributes:) {
  message = attributes[:message].gsub(/\breq_[A-Za-z0-9]+/, "req_*")
  [attributes[:exception_class], message, attributes[:severity], attributes[:source]].join
}
```

Only the grouping changes. The error keeps the message it was first reported with, and every occurrence records the message it was raised with in its context, so each id is still there to look up. Without the setting, errors are grouped exactly as before, so upgrading never regroups existing errors. Setting it does: an error recorded before then gets a new fingerprint, so its next occurrence starts a new error.

To give a grouped error a better name than the message it was first reported with, rename it from its page in the dashboard, for example from `upstream failed (req_abc123)` to `upstream failed`. The dashboard and later emails use the new name. Renaming doesn't merge errors or change what is grouped into one, which is the `fingerprint` proc's job: the fingerprint is computed from each exception as it is reported, never from the stored message, so new occurrences keep landing on the renamed error. The original message is still in the first occurrence's context, as `message`.

### Database Configuration

`config.solid_errors.connects_to` takes a custom database configuration hash that will be used in the abstract `SolidErrors::Record` Active Record model. This is required to use a different database than the main app ([but the primary database can also be used](#single-database-configuration)). For example:

```ruby
# Use a single separate DB for Solid Errors
config.solid_errors.connects_to = { database: { writing: :solid_errors, reading: :solid_errors } }
```

or

```ruby
# Use a separate primary/replica pair for Solid Errors
config.solid_errors.connects_to = { database: { writing: :solid_errors_primary, reading: :solid_errors_replica } }
```

#### Single Database Configuration

Running Solid Errors in a separate database is recommended, but it's also possible to use one single database for both the app and the errors. Just follow these steps to add errors to the primary database:

1. Copy the contents of `db/errors_schema.rb` into a normal migration and delete `db/errors_schema.rb`
2. Remove `config.solid_errors.connects_to` from your configuration files.
3. Migrate your database.

You won't have multiple databases, so `database.yml` doesn't need to have the errors database configuration.

#### Apps that use `schema_format = :sql`

The installer writes `db/errors_schema.rb`, but an app with `config.active_record.schema_format = :sql` looks for `db/errors_structure.sql` for the errors database.

On Rails 8.1 and later, keep the Ruby schema for the errors database only by setting `schema_format` on it in `config/database.yml`:

```yaml
production:
  errors:
    <<: *default
    database: storage/production_errors.sqlite3
    migrations_paths: db/errors_migrate
    schema_format: ruby
```

On earlier Rails versions, create the errors database, load the Ruby schema into it, and dump it as SQL for your database adapter:

```sh
bin/rails db:create:errors
bin/rails runner 'ActiveRecord::Tasks::DatabaseTasks.load_schema(ActiveRecord::Base.configurations.configs_for(env_name: Rails.env, name: "errors"), :ruby, "db/errors_schema.rb")'
bin/rails db:schema:dump:errors
```

This writes `db/errors_structure.sql`, which you commit in place of `db/errors_schema.rb`.

#### Disabling error tracking

Solid Errors is enabled by default. If you want to disable error tracking in a specific environment, you can set `enabled` to `false`:

```ruby
# config/environments/development.rb
config.solid_errors.enabled = false
```

When disabled, Solid Errors will not subscribe to the Rails error reporter and no errors will be recorded.

Disable it in every environment that loads the gem but has no errors database, such as development or test. Otherwise Solid Errors records errors to the primary database, fails with `Could not find table 'solid_errors'`, and in development and test that failure can hide the error you were looking for.

Configuration belongs in `config/environments/<environment>.rb`, not in `config/<environment>.rb`, which Rails does not load.

#### Authentication

Solid Errors does not restrict access out of the box. You must secure the dashboard yourself. However, it does provide basic HTTP authentication that can be used with basic authentication or Devise. All you need to do is setup a username and password.

There are two ways to setup a username and password. First, you can use the `SOLIDERRORS_USERNAME` and `SOLIDERRORS_PASSWORD` environment variables:

```ruby
ENV["SOLIDERRORS_USERNAME"] = "frodo"
ENV["SOLIDERRORS_PASSWORD"] = "ikeptmysecrets"
```

Second, you can set the `SolidErrors.username` and `SolidErrors.password` variables in an initializer:

```ruby
# Set authentication credentials for Solid Errors
config.solid_errors.username = Rails.application.credentials.solid_errors.username
config.solid_errors.password = Rails.application.credentials.solid_errors.password
```

Either way, if you have set a username and password, Solid Errors will use basic HTTP authentication. If you have not set a username and password, Solid Errors will not require any authentication to view the dashboard.

If you use Devise for authentication in your app, you can also restrict access to the dashboard by using their `authenticate` constraint in your routes file:

```ruby
authenticate :user, -> (user) { user.admin? } do
  mount SolidErrors::Engine, at: "/solid_errors"
end
```

You can also specify a different controller to use as the Solid Errors controller base class:

```ruby
# Override the base controller class with your own controller
config.solid_errors.base_controller_class = "YourAdminController"
```

#### JSON API

Solid Errors also serves the dashboard as JSON, for scripts and agents that read and resolve errors. It is off until you set a key, either with the `SOLIDERRORS_API_KEY` environment variable or in your configuration:

```ruby
config.solid_errors.api_key = Rails.application.credentials.dig(:solid_errors, :api_key)
```

Requests send the key as a bearer token, and a body as JSON. Paths are relative to where you mount the engine:

```sh
curl -H "Authorization: Bearer $SOLIDERRORS_API_KEY" https://example.com/solid_errors/api/errors

curl -X PATCH -H "Authorization: Bearer $SOLIDERRORS_API_KEY" -H "Content-Type: application/json" \
  -d '{"error": {"resolved": true}}' https://example.com/solid_errors/api/errors/1
```

| Request | Response |
| --- | --- |
| `GET /api/errors` | `{errors}`: the unresolved errors, latest occurrence first, each with `occurrences_count`, `first_seen_at` and `last_seen_at`; `?scope=resolved` lists the resolved ones |
| `GET /api/errors/:id` | the error with its `markdown` and a page of its `occurrences`, latest first, each with its filtered `backtrace` and `context`; `?page=` and `?items=` work as on the dashboard, and `pagination` gives the `page`, `pages`, `prev` and `next` |
| `PATCH /api/errors/:id` with `{"error": {"resolved": true}}` | the error, resolved now; `false` reopens it, anything else is refused with `422` |
| `DELETE /api/errors/:id` | `204`; an unresolved error is refused with `422`, as on the dashboard |

A wrong or missing key gets `401` and an unknown error `404`, both with an `error` message in JSON.

The API checks only the key: it does not inherit from `base_controller_class` and ignores `username` and `password`. Route constraints around the mount still apply to it, so behind a constraint that needs a session, such as Devise's `authenticate`, the API can't be reached with a key alone. To use it, mount the engine outside the constraint and protect the dashboard with `username` and `password` or `base_controller_class` instead.

#### Email notifications

Solid Errors _can_ send email notifications whenever an error occurs, if your application has ActionMailer already properly setup to send emails. However, in order to activate this feature you must define the email address(es) to send the notifications to. Optionally, you can also define the email address to send the notifications from (useful if your email provider only allows emails to be sent from a predefined list of addresses) or simply turn off this feature altogether. You can also define a subject prefix for the email notifications to quickly identify the source of the error.

There are two ways to configure email notifications. First, you can use environment variables:

```sh
SOLIDERRORS_SEND_EMAILS=true # defaults to false
SOLIDERRORS_EMAIL_FROM=errors@myapp.com # defaults to solid_errors@noreply.com
SOLIDERRORS_EMAIL_TO=devs@myapp.com # no default, must be set
SOLIDERRORS_EMAIL_SUBJECT_PREFIX="[Application name][Environment]" # no default, optional
```

Second, you can set the values via the configuration object, which takes precedence over the environment variables:

```ruby
# Set authentication credentials and optional subject prefix for Solid Errors
config.solid_errors.send_emails = true
config.solid_errors.email_from = "errors@myapp.com"
config.solid_errors.email_to = "devs@myapp.com"
config.solid_errors.email_subject_prefix = "[#{Rails.application.name}][#{Rails.env}]"
```

If you have set `send_emails` to `true` and have set an `email_to` address, Solid Errors will send an email notification whenever an error occurs. If you have not set `send_emails` to `true` or have not set an `email_to` address, Solid Errors will not send any email notifications.

To be emailed only when an error is new, or when a resolved error occurs again, rather than for every occurrence:

```ruby
config.solid_errors.email_every_occurrence = false # defaults to true
```

The subject names the error, and says when a resolved error has occurred again (`🔥 TimeoutError (reopened)`). To build it yourself, set `email_subject` to a proc. It is called with the error, the occurrence, and `reason`: `:created` or `:reopened` when the occurrence opened its error, `nil` for any other. `email_subject_prefix` is still added in front of what it returns.

```ruby
config.solid_errors.email_subject = ->(error:, occurrence:, reason:) {
  # Counting up to this occurrence, rather than all of them, gives the same answer however late the email is sent
  count = error.occurrences.where(id: ..occurrence.id).count
  subject = "#{error.severity_emoji} #{error.exception_class}"

  case reason
  when :reopened then "🔄 REOPENED: #{subject}"
  when :resolved then "✅ RESOLVED: #{error.exception_class}"
  else count.in?([10, 100, 1_000]) ? "#{subject} (#{count.ordinalize} occurrence)" : subject
  end
}
```

The error email can also be sent for events of your own, such as an error being resolved or occurring unusually often. Whatever reason you pass reaches `email_subject`, as `:resolved` does in the example above:

```ruby
# config/initializers/solid_errors.rb
ActiveSupport::Notifications.subscribe("error_resolved.solid_errors") do |event|
  occurrence = event.payload[:error].occurrences.last
  SolidErrors::ErrorMailer.error_occurred(occurrence, :resolved).deliver_later if occurrence && SolidErrors.send_emails?
end
```

#### Lifecycle events

Solid Errors publishes [Active Support notifications](https://guides.rubyonrails.org/active_support_instrumentation.html) once each change is committed, so you can send errors to Slack, a webhook or anywhere else:

| Event | When | Payload |
| --- | --- | --- |
| `error_created.solid_errors` | An error is recorded for the first time | `:error`, `:occurrence` |
| `error_reopened.solid_errors` | A resolved error occurs again | `:error`, `:occurrence` |
| `error_resolved.solid_errors` | An error is marked as resolved | `:error` |
| `occurrence_created.solid_errors` | Any occurrence is recorded, including those above | `:error`, `:occurrence` |

```ruby
# config/initializers/solid_errors.rb
ActiveSupport::Notifications.subscribe(/\Aerror_(created|reopened)\.solid_errors\z/) do |event|
  error = event.payload[:error]
  SlackNotifier.post("#{error.exception_class}: #{error.message}")
end
```

#### Automatically destroying old records

Setting `destroy_after` to a duration will allow Solid Errors to be self-maintaining by peridically destroying **resolved** records that are older than that value. The value provided must respond to `.ago`.

```ruby
# Automatically destroy records older than 30 days
config.solid_errors.destroy_after = 30.days
```

```ruby
# Automatically destroy records older than 6 months
config.solid_errors.destroy_after = 6.months
```

#### Checking the schema after an upgrade

When a release changes the schema, [UPGRADE.md](UPGRADE.md) describes the migration. To have your test suite fail until you've applied it, assert that the errors database has everything the installed version uses:

```ruby
# test/solid_errors_test.rb
require "test_helper"

class SolidErrorsTest < ActiveSupport::TestCase
  test "the errors database is up to date" do
    assert SolidErrors.migrated?
  end
end
```

### Examples

There are only two screens in the dashboard.

* the index view of all unresolved errors:

![image description](images/index-screenshot.png)

* and the show view of a particular error:

![image description](images/show-screenshot.png)

### Usage with API-only Applications

If your Rails application is an API-only application (generated with the `rails new --api` command), you will need to add the following middleware to your `config/application.rb` file in order to use the dashboard UI provided by Solid Errors:

```ruby
# /config/application.rb
config.middleware.use ActionDispatch::Cookies
config.middleware.use ActionDispatch::Session::CookieStore
config.middleware.use ActionDispatch::Flash
```

### Overwriting the views

You can find the views in [`app/views`](https://github.com/fractaledmind/solid_errors/tree/main/app/views).

```bash
app/views/
├── layouts
│   └── solid_errors
│       ├── _style.html
│       └── application.html.erb
└── solid_errors
    ├── error_mailer
    │   ├── error_occurred.html.erb
    │   └── error_occurred.text.erb
    ├── errors
    │   ├── _actions.html.erb
    │   ├── _error.html.erb
    │   ├── _row.html.erb
    │   ├── index.html.erb
    │   └── show.html.erb
    ├── occurrences
    │   ├── _collection.html.erb
    │   └── _occurrence.html.erb
    └── shared
        └── _pages.html.erb
```

You can always take control of the views by creating your own views and/or partials at these paths in your application. For example, if you wanted to overwrite the application layout, you could create a file at `app/views/layouts/solid_errors/application.html.erb`. If you wanted to remove the footer and the automatically disappearing flash messages, as one concrete example, you could define that file as:

```erb
<!DOCTYPE html>
<html>
  <head>
    <title>Solid Errors</title>
    <%= csrf_meta_tags %>
    <%= csp_meta_tag %>

    <%= render "layouts/solid_errors/style" %>
  </head>
  <body class="pb-4">
    <main class="container mx-auto mt-4">
      <%= content_for?(:content) ? yield(:content) : yield %>
    </main>

    <div class="fixed top-0 left-0 right-0 text-center py-2">
      <% if notice.present? %>
        <p class="py-2 px-3 bg-green-50 text-green-500 font-medium rounded-lg inline-block">
          <%= notice %>
        </p>
      <% end %>

      <% if alert.present? %>
        <p class="py-2 px-3 bg-red-50 text-red-500 font-medium rounded-lg inline-block">
          <%= alert %>
        </p>
      <% end %>
    </div>
  </body>
</html>
```


### Locales

The dashboard is written in English and renders in English whenever your app allows the `:en` locale. If `config.i18n.available_locales` leaves out `:en`, the dashboard renders in your app's locale instead, and you will need to provide the `datetime.distance_in_words.short` translations from [`config/locales/en.yml`](config/locales/en.yml) in that locale.

## Sponsors

<p align="center">
  <em>Proudly sponsored by</em>
</p>
<p align="center">
  <a href="https://www.honeybadger.io?utm_source=fractaledmind&utm_medium=open-source&utm_campaign=solid_errors">
    <img src="https://honeybadger-static.s3.amazonaws.com/brand_assets/honeybadger_logo/honeybadger_logo.svg" width="575" />
  </a>
</p>

## Development

After checking out the repo, run `bin/setup` to install dependencies. Then, run `rake test` to run the tests. You can also run `bin/console` for an interactive prompt that will allow you to experiment. If you want to set up a local development database, run `rake db:migrate`.

To install this gem onto your local machine, run `bundle exec rake install`. To release a new version, update the version number in `version.rb`, and then run `bundle exec rake release`, which will create a git tag for the version, push git commits and the created tag, and push the `.gem` file to [rubygems.org](https://rubygems.org).

## Contributing

Bug reports and pull requests are welcome on GitHub at https://github.com/fractaledmind/solid_errors. This project is intended to be a safe, welcoming space for collaboration, and contributors are expected to adhere to the [code of conduct](https://github.com/fractaledmind/solid_errors/blob/main/CODE_OF_CONDUCT.md).

## License

The gem is available as open source under the terms of the [MIT License](https://opensource.org/licenses/MIT).

## Code of Conduct

Everyone interacting in the SolidErrors project's codebases, issue trackers, chat rooms and mailing lists is expected to follow the [code of conduct](https://github.com/fractaledmind/solid_errors/blob/main/CODE_OF_CONDUCT.md).
