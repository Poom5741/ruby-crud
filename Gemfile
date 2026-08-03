source 'https://rubygems.org'

# ============================================================
# Core Rails framework
# ============================================================
# Bundle edge Rails instead: gem "rails", github: "rails/rails", branch: "main"
gem 'rails', '~> 8.1.3'

# The modern asset pipeline for Rails [https://github.com/rails/propshaft]
# Propshaft replaced Sprockets in Rails 8 — simpler, faster, less magic.
gem 'propshaft'

# Use postgresql as the database for Active Record
gem 'pg', '~> 1.1'

# Use the Puma web server [https://github.com/puma/puma]
# Puma is a multi-threaded web server — faster than WEBrick for concurrent requests
gem 'puma', '>= 5.0'

# Use JavaScript with ESM import maps [https://github.com/rails/importmap-rails]
# Importmaps eliminate the need for webpack/bundler for most JS in Rails 8
gem 'importmap-rails'

# Hotwire's SPA-like page accelerator [https://turbo.hotwired.dev]
# Turbo intercepts link clicks and form submissions, replacing only the <body>
# without full page reloads — the foundation of modern Rails UX
gem 'turbo-rails'

# Hotwire's modest JavaScript framework [https://stimulus.hotwired.dev]
# Stimulus adds small behavioral JS controllers to HTML; sprinkles, not frameworks
gem 'stimulus-rails'

# Use Tailwind CSS [https://github.com/rails/tailwindcss-rails]
# Tailwind v4 via tailwindcss-rails wraps the Tailwind CLI binary
gem 'tailwindcss-rails'

# Build JSON APIs with ease [https://github.com/rails/jbuilder]
# Jbuilder provides a DSL for declaring JSON structures (used in Wave 8 API)
gem 'jbuilder'

# Windows does not include zoneinfo files, so bundle the tzinfo-data gem
gem 'tzinfo-data', platforms: %i[windows jruby]

# Reduces boot times through caching; required in config/boot.rb
# Bootsnap precompiles Ruby files and caches them for faster startup
gem 'bootsnap', require: false

# Deploy this application anywhere as a Docker container [https://kamal-deploy.org]
gem 'kamal', require: false

# Add HTTP asset caching/compression and X-Sendfile acceleration to Puma
gem 'thruster', require: false

# Use Active Storage variants [https://guides.rubyonrails.org/active_storage_overview.html#transforming-images]
# image_processing provides the .variant() method on Active Storage attachments
# (requires libvips system library, installed in Dockerfile)
gem 'image_processing', '~> 2.0'

# ============================================================
# Authentication (Wave 3)
# ============================================================
# Devise provides complete authentication: sign up, sign in, sign out,
# password reset, email confirmation, and more. It's modular — you only
# include the modules you need via the 'devise' call in your model.
gem 'devise'

# ============================================================
# Authorization (Wave 6 - also needed by workers 2)
# ============================================================
# Pundit provides policy-based authorization using plain Ruby classes.
# Each model has a corresponding Policy class that defines who can do what.
# Simpler and more explicit than CanCanCan's ability-based approach.
gem 'pundit'

# ============================================================
# Pagination (Wave 5 - also needed by worker 3)
# ============================================================
# Pagy is the fastest Ruby pagination gem (10-40x faster than Kaminari/WillPaginate).
# It's stateless and doesn't use database COUNT queries like Kaminari does.
gem 'pagy'

# ============================================================
# Development & Test gems
# ============================================================
group :development, :test do
  # See https://guides.rubyonrails.org/debugging_rails_applications.html
  gem 'debug', platforms: %i[mri windows], require: 'debug/prelude'

  # Audits gems for known security defects
  gem 'bundler-audit', require: false

  # Static analysis for security vulnerabilities
  gem 'brakeman', require: false

  # ============================================================
  # Testing: RSpec + FactoryBot + Shoulda Matchers + Faker
  # ============================================================
  # RSpec is the most popular Ruby testing framework.
  # It uses a describe/context/it DSL that reads like plain English.
  # WHY RSPEC OVER MINITEST?
  # - More expressive DSL and failure messages
  # - Rich ecosystem (shared_examples, custom matchers)
  # - Better support for test doubles/mocks
  gem 'rspec-rails'

  # FactoryBot replaces fixtures with Ruby factory definitions.
  # WHY FACTORIES OVER FIXTURES?
  # - Factories are defined in code (readable, reusable)
  # - Each test only creates the data it needs (explicit dependencies)
  # - Traits allow variations without duplication
  gem 'factory_bot_rails'

  # Shoulda Matchers provides one-line RSpec matchers for Rails validation,
  # association, routing, and controller testing.
  # e.g., `it { should validate_presence_of(:name) }` tests the validation with one line
  gem 'shoulda-matchers'

  # Faker generates realistic fake data (names, emails, lorem ipsum, etc.)
  # Used in factories to create varied test data rather than hardcoded strings
  gem 'faker'
end

group :development do
  # Use console on exceptions pages [https://github.com/rails/web-console]
  gem 'web-console'

  # Foreman reads Procfile.dev and starts multiple processes (Rails + Tailwind watcher)
  # When you run 'bin/dev', it delegates to Foreman to start all defined processes
  gem 'foreman', require: false

  # ============================================================
  # RuboCop: Ruby Style & Lint Checking
  # ============================================================
  # RuboCop enforces consistent Ruby code style across the team.
  # These plugins extend RuboCop for Rails, RSpec, FactoryBot, and performance.
  gem 'rubocop', require: false
  gem 'rubocop-factory_bot', require: false
  gem 'rubocop-performance', require: false
  gem 'rubocop-rails', require: false
  gem 'rubocop-rspec', require: false
end
