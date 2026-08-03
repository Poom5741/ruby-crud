# rails_helper.rb — RSpec configuration for Rails
#
# This file is loaded by every spec file that requires 'rails_helper'.
# It sets up the Rails environment for testing and configures testing tools.
#
# WHY RSPEC OVER MINITEST?
# RSpec uses a BDD (Behavior-Driven Development) style: describe what behavior
# you expect, rather than just testing methods. The DSL reads like English:
#   describe "User" do
#     it "validates presence of name" do ...
#
# RSpec has a rich ecosystem: shared_examples, custom matchers, metadata filtering.

require 'spec_helper'
# Force RAILS_ENV to 'test' unconditionally.
# The docker-compose.yml sets RAILS_ENV=development in the container environment,
# which prevents `||=` from applying. We must override it here to ensure specs
# always run against the test configuration (test DB, test hosts, etc.).
ENV['RAILS_ENV'] = 'test'
require_relative '../config/environment'

# Abort if somehow running in production — protects against accidental data deletion
abort('The Rails environment is running in production mode!') if Rails.env.production?

require 'rspec/rails'

# Ensures the test database schema is up-to-date with current migrations.
# If migrations are pending, it raises an error with a helpful message.
# This prevents tests from running against a stale schema.
begin
  ActiveRecord::Migration.maintain_test_schema!
rescue ActiveRecord::PendingMigrationError => e
  abort e.to_s.strip
end

RSpec.configure do |config|
  # ============================================================
  # FactoryBot — generates test data using factory definitions
  # ============================================================
  # Including FactoryBot::Syntax::Methods allows using factory methods
  # without the FactoryBot prefix in specs:
  #   create(:user)       instead of FactoryBot.create(:user)
  #   build(:post)        instead of FactoryBot.build(:post)
  #   build_stubbed(:user) — creates an object without DB persistence
  config.include FactoryBot::Syntax::Methods

  # ============================================================
  # Transaction isolation — keeps tests independent
  # ============================================================
  # Each test runs in a database transaction that's ROLLED BACK after the test.
  # This means database changes in one test DON'T affect other tests.
  # This is faster than truncating tables (no DELETE operations) and avoids
  # test ordering dependencies. No database_cleaner gem needed!
  #
  # WHY NO database_cleaner?
  # Rails + RSpec handle transactional cleanup natively via use_transactional_fixtures.
  # database_cleaner is only needed for special cases (Capybara JS tests, multiple DBs).
  config.fixture_paths = [Rails.root.join('spec/fixtures')]
  config.use_transactional_fixtures = true

  # ============================================================
  # Filter backtrace noise from Rails framework internals
  # ============================================================
  # When a test fails, the backtrace shows the full call stack.
  # This filter removes Rails gem paths, showing only YOUR code's stack frames.
  # Much easier to find where YOUR code went wrong.
  config.filter_rails_from_backtrace!

  # ============================================================
  # Devise test helpers — sign in/out in request specs
  # ============================================================
  # Devise::Test::IntegrationHelpers provides:
  #   sign_in(user)  — signs in a user for the current request spec
  #   sign_out(user) — signs out a user
  #
  # WHY type: :request only?
  # We scope this to request specs (integration tests) since that's where
  # authentication flows are tested. Model specs don't need HTTP session helpers.
  # Added here AFTER Devise is installed (Wave 3) — not in Wave 2 — because
  # including helpers before the gem is installed would raise a LoadError.
  config.include Devise::Test::IntegrationHelpers, type: :request
end

# ============================================================
# Shoulda Matchers — one-line Rails-specific RSpec matchers
# ============================================================
# Without Shoulda Matchers, testing a simple validation like validates :name, presence: true
# requires 3-5 lines. With Shoulda:
#   it { should validate_presence_of(:name) }     # 1 line!
#   it { should have_many(:posts) }               # tests associations
#   it { should belong_to(:user) }
#   it { should define_enum_for(:role) }
#
# The matchers test the actual Active Record behavior, not just the declaration.
Shoulda::Matchers.configure do |config|
  config.integrate do |with|
    with.test_framework :rspec   # Tell Shoulda to use RSpec's matchers
    with.library :rails          # Enable all Rails-specific matchers (model, controller, routing)
  end
end
