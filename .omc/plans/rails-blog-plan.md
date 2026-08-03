# Implementation Plan: Rails Blog — Architecture Learning Project

**Status:** PENDING APPROVAL (Consensus achieved — Architect + Critic approved)
**Source:** `.omc/specs/deep-interview-rails-blog.md`
**Created:** 2026-05-29
**Revised:** 2026-05-29

---

## Requirements Summary

Build a Dockerized Ruby on Rails 8 blog application as an educational project to understand Rails architecture and production-ready patterns. The blog includes public-facing pages, an admin panel, REST JSON API, and integrates popular gems (Devise, Pundit, Active Storage, RSpec, RuboCop). Code must be well-commented and accompanied by an architecture README.

## RALPLAN-DR Summary

### Principles
1. **Docker-first development** — All services run inside Docker; no local Ruby/Rails install required
2. **Convention over Configuration** — Follow Rails 8 defaults and idioms wherever possible; explicitly handle or skip Rails 8 defaults (Solid trifecta) that are outside scope
3. **Layered complexity** — Build in waves so each layer is independently verifiable before the next begins; no forward references to components installed in later waves
4. **Educational clarity** — Code comments explain WHY (Rails conventions, design patterns), not just WHAT; every helper method and callback is defined, not just referenced
5. **Production-realistic patterns** — Use the same gems, testing, and CI setup a real Rails team would

### Decision Drivers
1. **Learning value** — Every architectural choice must maximize understanding of Rails internals
2. **Docker compatibility** — All tooling must work within a containerized environment without host dependencies
3. **Industry standard** — Gem and tool choices reflect what most Rails teams use in 2025-2026

### Viable Options

**Option A: Docker-first generation with two-phase bootstrap (Recommended)**
- Phase 1: Use a minimal temporary Docker container (just Ruby + Rails gem) to run `rails new`
- Phase 2: After the app is generated, create the real multi-stage Dockerfile for ongoing development
- All development happens via `docker compose` — no local Ruby needed
- Pros: True Docker-first workflow; reproducible; matches stated requirement; works regardless of host Ruby version; avoids the chicken-and-egg Gemfile problem
- Cons: Slightly slower feedback loop (exec into container for generators); two-phase bootstrap adds initial setup steps

**Option B: Local Ruby + Dockerize after**
- Install Ruby 3.3+ locally (via mise/rbenv), run `rails new` on host, then add Docker config
- Pros: Faster initial generation; easier to run generators
- Cons: Requires host Ruby install; contradicts "everything via Docker" requirement; environment drift risk
- **Invalidation rationale:** User explicitly requested "everything run via Docker" — this option directly contradicts that constraint

## Acceptance Criteria (from spec)

- [ ] AC-1: `docker compose up` starts the full application (Rails + PostgreSQL)
- [ ] AC-2: Public blog page lists published posts with pagination
- [ ] AC-3: Individual post page shows post content, categories, and comments
- [ ] AC-4: Users can sign up, sign in, and sign out via Devise
- [ ] AC-5: Admin users can create, edit, publish/unpublish, and delete posts
- [ ] AC-6: Admin users can manage categories (CRUD)
- [ ] AC-7: Admin users can moderate (delete) comments
- [ ] AC-8: Regular users can leave comments on published posts
- [ ] AC-9: Posts support featured image uploads via Active Storage
- [ ] AC-10: Posts can be assigned to multiple categories (many-to-many via join table)
- [ ] AC-11: Posts have draft/published status with published_at timestamp
- [ ] AC-12: Pundit policies enforce authorization (admin vs regular user)
- [ ] AC-13: REST JSON API endpoints for listing/showing posts and comments
- [ ] AC-14: RSpec test suite covers models, controllers, policies, and request specs
- [ ] AC-15: RuboCop passes with zero offenses
- [ ] AC-16: GitHub Actions CI runs tests and linting on push
- [ ] AC-17: Code includes comments explaining Rails conventions and architectural decisions
- [ ] AC-18: README documents project structure, key Rails concepts, and how each piece connects
- [ ] AC-19: Database seeded with sample data for immediate exploration

## Implementation Steps

### Wave 1: Docker Bootstrap + Rails Skeleton (AC-1)

**Goal:** Bootable Rails 8 app in Docker with PostgreSQL, using a two-phase bootstrap to solve the Gemfile chicken-and-egg problem.

**Step 1.1: Bootstrap Phase 1 — Generate the Rails app**
- Create a minimal `Dockerfile.bootstrap`:
  ```dockerfile
  FROM ruby:3.3-slim
  RUN apt-get update && apt-get install -y build-essential libpq-dev git
  RUN gem install rails
  WORKDIR /app
  ```
- Run `rails new` using this temporary image:
  ```bash
  docker build -f Dockerfile.bootstrap -t rails-bootstrap .
  docker run --rm -v "$(pwd)":/app rails-bootstrap \
    rails new . --database=postgresql --css=tailwind --skip-test --skip-docker --skip-solid --force
  ```
- Flags explained:
  - `--database=postgresql` — PostgreSQL adapter
  - `--css=tailwind` — Tailwind CSS via tailwindcss-rails gem (Tailwind v4)
  - `--skip-test` — We'll use RSpec instead of Minitest
  - `--skip-docker` — Prevents Rails from generating its own Dockerfile (we write our own)
  - `--skip-solid` — Skips Solid Queue/Cache/Cable (outside scope; these are Rails 8 defaults for background jobs, caching, and WebSockets — mentioned in README for educational value)
  - `--force` — Overwrite any existing files in the directory
- Clean up: `rm Dockerfile.bootstrap`
- Comment: explain what `rails new` generates and what each skip flag prevents

**Step 1.2: Bootstrap Phase 2 — Create the real Dockerfile**
- File: `Dockerfile`
- Multi-stage build: `FROM ruby:3.3-slim AS base`
- Build stage: install build-essential, libpq-dev, libvips (for Active Storage image processing)
- Runtime stage: copy gems + app, expose port 3000
- Entrypoint: `bin/rails server -b 0.0.0.0`
- Comment: explain multi-stage builds (smaller final image), why libvips is needed, and the `-b 0.0.0.0` binding for Docker

**Step 1.3: Create docker-compose.yml**
- File: `docker-compose.yml`
- Services:
  - `db`: PostgreSQL 16 with health check (`pg_isready`), persistent named volume, environment vars for POSTGRES_PASSWORD
  - `web`: Rails app, port 3000:3000, depends_on `db` with `condition: service_healthy`, code volume mount for live reload
- Command: `bin/dev` (runs Foreman with Procfile.dev for Rails server + Tailwind watcher)
- Environment section with inline DATABASE_URL:
  ```yaml
  environment:
    DATABASE_URL: postgres://postgres:password@db:5432/ruby_crud_development
  ```
- Comment: explain service orchestration, named volumes, health checks, `depends_on` conditions

**Step 1.4: Create environment file management**
- File: `.env.example` — template with `DATABASE_URL`, `RAILS_ENV`
- Add `.env` to `.gitignore`
- Comment: explain environment variable management in Docker (env_file vs environment section)

**Step 1.5: Create .dockerignore**
- File: `.dockerignore`
- Exclude: `.git`, `tmp`, `log`, `node_modules`, `.omc`, `storage`, `.env`

**Step 1.6: Configure database.yml for Docker**
- File: `config/database.yml`
- Update default section: `url: <%= ENV["DATABASE_URL"] %>`
- Ensure test database uses separate name: `ruby_crud_test`
- Comment: explain `DATABASE_URL` precedence, why Docker networking requires service names instead of `localhost`

**Step 1.7: Configure Procfile.dev for Tailwind watcher**
- File: `Procfile.dev` (may already be generated by `rails new --css=tailwind`)
- Ensure it includes both:
  ```
  web: bin/rails server -b 0.0.0.0 -p 3000
  css: bin/rails tailwindcss:watch
  ```
- Ensure `foreman` gem is in Gemfile development group (or use `bin/dev` which Rails 8 generates)
- Comment: explain why Tailwind CSS v4 needs a watch process in development (compiles on-the-fly), and what `Procfile.dev` does

**Step 1.8: Build and verify**
- `docker compose build`
- `docker compose up`
- `docker compose exec web rails db:create` (creates both dev and test databases)
- Verify Rails welcome page at localhost:3000
- Verify PostgreSQL connection via `docker compose exec web rails db:migrate:status`
- Comment: explain the Docker Compose lifecycle (build → up → exec)

**Verification:** `docker compose up` runs without errors, Rails welcome page accessible at localhost:3000, PostgreSQL connected, Tailwind CSS compiling

---

### Wave 2: Testing & Linting Infrastructure (AC-14, AC-15)

**Goal:** RSpec + RuboCop configured and passing before any feature code

**Step 2.1: Add testing gems to Gemfile**
- File: `Gemfile`
- Add to `:development, :test` group: `rspec-rails`, `factory_bot_rails`, `shoulda-matchers`, `faker`
- Add to `:development` group: `rubocop`, `rubocop-rails`, `rubocop-rspec`, `rubocop-factory_bot`, `rubocop-performance`
- Run: `docker compose exec web bundle install`

**Step 2.2: Initialize RSpec**
- Run: `docker compose exec web rails generate rspec:install`
- Creates: `spec/spec_helper.rb`, `spec/rails_helper.rb`, `.rspec`
- Configure `rails_helper.rb`:
  - Include FactoryBot syntax methods: `config.include FactoryBot::Syntax::Methods`
  - Configure Shoulda Matchers for Rails + RSpec
  - Use RSpec's built-in transaction strategy (no `database_cleaner` gem needed — Rails + RSpec handle this natively)
  - Note: Devise test helpers will be added in Wave 3 after Devise is installed (Principle #3: no forward references)
- Comment: explain RSpec vs Minitest, what each config block does, why transactions roll back test data automatically

**Step 2.3: Configure RuboCop**
- File: `.rubocop.yml`
- Require: `rubocop-rails`, `rubocop-rspec`, `rubocop-factory_bot`, `rubocop-performance`
- Set target Ruby version (3.3), max line length (120), exclude generated files (`db/schema.rb`, `bin/`, `node_modules/`)
- Run: `docker compose exec web rubocop --autocorrect` on generated code
- Comment: explain why consistent style matters in team settings, what each rubocop plugin covers

**Step 2.4: Add binstubs**
- Ensure `docker compose exec web bundle exec rspec` and `docker compose exec web bundle exec rubocop` work
- Comment: explain binstubs and `bundle exec`

**Verification:** `docker compose exec web bundle exec rspec` runs (0 examples, 0 failures), `docker compose exec web bundle exec rubocop` passes with 0 offenses

---

### Wave 3: Authentication & User Model (AC-4)

**Goal:** Devise authentication with admin/reader roles

**Step 3.1: Install Devise**
- Add `devise` to Gemfile, run: `docker compose exec web bundle install`
- Run: `docker compose exec web rails generate devise:install`
- Configure `config/initializers/devise.rb`:
  - Set `config.mailer_sender = 'noreply@example.com'`
  - Set `config.navigational_formats = ['*/*', :html, :turbo_stream]` (required for Turbo compatibility)
- Configure `config/environments/development.rb`:
  - Add `config.action_mailer.default_url_options = { host: 'localhost', port: 3000 }` (required by Devise)
- Add Devise test helpers to `rails_helper.rb` (deferred from Wave 2):
  - `config.include Devise::Test::IntegrationHelpers, type: :request`
- Comment: explain Devise's modular architecture (database_authenticatable, registerable, recoverable, validatable, etc.)

**Step 3.2: Generate Devise views for Tailwind customization**
- Run: `docker compose exec web rails generate devise:views`
- This generates customizable views in `app/views/devise/` that can be styled with Tailwind
- Comment: explain why generating views is needed (default Devise views are unstyled and not customizable)

**Step 3.3: Generate User model**
- Run: `docker compose exec web rails generate devise User`
- Before running migration, add to the generated migration:
  - `t.integer :role, default: 0, null: false`
  - `t.string :name, null: false`
- File: `app/models/user.rb`
  - Add enum: `enum :role, { reader: 0, admin: 1 }`
  - Add validations: `validates :name, presence: true`
  - Comment: explain enum pattern, Devise modules, how `role` enables authorization, why `default: 0` means new users are readers

**Step 3.4: Run migration**
- `docker compose exec web rails db:migrate`
- Verify: `docker compose exec web rails db:migrate:status` shows User table as `up`

**Step 3.5: Configure Devise sign-out for Turbo**
- In layouts/views, use `button_to` for sign-out (NOT `link_to method: :delete`):
  ```erb
  <%= button_to "Sign out", destroy_user_session_path, method: :delete %>
  ```
- Comment: explain why Rails 8 + Turbo requires `button_to` (generates a real form with DELETE method) instead of `link_to method: :delete` (relied on rails-ujs which Turbo replaced)

**Step 3.6: Create User factory**
- File: `spec/factories/users.rb`
- Use Faker for email and name: `Faker::Internet.email`, `Faker::Name.name`
- Traits: `:admin` (sets role to admin), `:reader` (default)
- Comment: explain FactoryBot traits, sequences, and why factories > fixtures

**Step 3.7: Write User model specs**
- File: `spec/models/user_spec.rb`
- Test: validations (name presence), enum values, role methods (`admin?`, `reader?`), Devise modules
- Use Shoulda Matchers: `it { should validate_presence_of(:name) }`, `it { should define_enum_for(:role) }`
- Comment: explain model spec structure, Shoulda Matchers DSL

**Verification:** `docker compose exec web bundle exec rspec spec/models/user_spec.rb` passes, sign up/sign in pages accessible at `/users/sign_up` and `/users/sign_in`, sign out works via button

---

### Wave 4: Core Models — Post, Category, Comment (AC-10, AC-11)

**Goal:** All domain models with relationships, validations, and migrations. Active Storage is already installed by `rails new` (it's a Rails default), so `has_one_attached` is safe to use.

**Step 4.1: Generate Post model**
- Run: `docker compose exec web rails generate model Post title:string body:text status:integer slug:string published_at:datetime user:references`
- Add to migration: `add_index :posts, :slug, unique: true`, `add_index :posts, :status`
- File: `app/models/post.rb`
  - `belongs_to :user`
  - `has_many :comments, dependent: :destroy`
  - `has_many :categorizations, dependent: :destroy`
  - `has_many :categories, through: :categorizations`
  - `has_one_attached :featured_image` (Active Storage tables already exist from `rails new`)
  - `enum :status, { draft: 0, published: 1 }`
  - Validations: title (presence, length: max 255), body (presence), slug (presence, uniqueness)
  - Callbacks: `before_validation :generate_slug, on: :create`
  - Private method: `def generate_slug; self.slug = title&.parameterize; end`
  - Scopes: `scope :published, -> { where(status: :published) }`, `scope :recent, -> { order(published_at: :desc) }`
  - Comment: explain `has_many :through`, `enum`, `scope`, `dependent: :destroy`, `has_one_attached`, callback lifecycle, and why Active Storage tables are auto-generated by Rails

**Step 4.2: Generate Category model**
- Run: `docker compose exec web rails generate model Category name:string slug:string description:text`
- Add to migration: `add_index :categories, :slug, unique: true`, `add_index :categories, :name, unique: true`
- File: `app/models/category.rb`
  - `has_many :categorizations, dependent: :destroy`
  - `has_many :posts, through: :categorizations`
  - Validations: name (presence, uniqueness), slug (presence, uniqueness)
  - Callback: `before_validation :generate_slug, on: :create`
  - Private method: `def generate_slug; self.slug = name&.parameterize; end`
  - Comment: explain many-to-many via join table vs HABTM, and why `has_many :through` is preferred (more flexible, allows additional attributes on the join)

**Step 4.3: Generate Categorization join model**
- Run: `docker compose exec web rails generate model Categorization post:references category:references`
- Add to migration: `add_index :categorizations, [:post_id, :category_id], unique: true`
- File: `app/models/categorization.rb`
  - `belongs_to :post`
  - `belongs_to :category`
  - Validation: `validates :post_id, uniqueness: { scope: :category_id }`
  - Comment: explain join tables, composite unique indexes, why a model (not just HABTM) gives flexibility for future attributes

**Step 4.4: Generate Comment model**
- Run: `docker compose exec web rails generate model Comment body:text user:references post:references`
- File: `app/models/comment.rb`
  - `belongs_to :user`
  - `belongs_to :post`
  - Validations: body (presence, length: max 1000)
  - Scope: `scope :recent, -> { order(created_at: :desc) }`
  - Comment: explain `belongs_to` (required by default in Rails 5+), counter_cache potential, why scopes > class methods for chainability

**Step 4.5: Run migrations**
- `docker compose exec web rails db:migrate`
- Verify: `docker compose exec web rails db:migrate:status` shows all tables as `up`

**Step 4.6: Create factories + model specs**
- Files: `spec/factories/posts.rb`, `spec/factories/categories.rb`, `spec/factories/categorizations.rb`, `spec/factories/comments.rb`
- Use Faker: `Faker::Lorem.sentence` for titles, `Faker::Lorem.paragraphs(number: 3).join("\n\n")` for body
- Post factory with optional `featured_image` trait using `fixture_file_upload`:
  ```ruby
  trait :with_image do
    after(:build) do |post|
      post.featured_image.attach(
        io: File.open(Rails.root.join('spec/fixtures/files/test_image.jpg')),
        filename: 'test_image.jpg',
        content_type: 'image/jpeg'
      )
    end
  end
  ```
- Include a small test image at `spec/fixtures/files/test_image.jpg`
- Files: `spec/models/post_spec.rb`, `spec/models/category_spec.rb`, `spec/models/categorization_spec.rb`, `spec/models/comment_spec.rb`
- Test: all validations, associations, scopes, callbacks, enum values
- Comment: explain association matchers (`it { should have_many(:comments) }`), callback testing, factory traits for attachments

**Verification:** All model specs pass (`docker compose exec web bundle exec rspec spec/models/`), `docker compose exec web rails console` can create/query all entities with associations

---

### Wave 5: Public Blog Controllers & Views (AC-2, AC-3, AC-8)

**Goal:** Public-facing blog with post listing, post detail, commenting, and a Turbo Stream example

**Step 5.1: Add pagination gem**
- Add `pagy` to Gemfile, run: `docker compose exec web bundle install`
- Include `Pagy::Backend` in `ApplicationController`
- Include `Pagy::Frontend` in `ApplicationHelper`
- Comment: explain pagination strategies, N+1 query prevention with `includes`, why Pagy is lighter than Kaminari

**Step 5.2: Create PostsController (public)**
- File: `app/controllers/posts_controller.rb`
  - `index`: list published posts with pagination, `Post.published.recent.includes(:user, :categories)` to prevent N+1
  - `show`: `Post.published.find_by!(slug: params[:slug])`, load comments with `.includes(:user)`
  - Comment: explain `before_action`, `includes` (eager loading vs N+1), the full MVC request lifecycle (browser → route → controller → model → view → response)

**Step 5.3: Create CommentsController (public)**
- File: `app/controllers/comments_controller.rb`
  - `create`: nested under post, requires authentication (`before_action :authenticate_user!`)
  - Build comment: `@post.comments.build(comment_params.merge(user: current_user))`
  - On success: respond with Turbo Stream to append new comment (no full page reload)
  - On failure: redirect back with flash alert
  - Comment: explain nested resources, Turbo Stream responses over HTTP (not WebSocket — this is NOT Action Cable), flash messages, redirect vs render

**Step 5.4: Create comment Turbo Stream response**
- File: `app/views/comments/create.turbo_stream.erb`
  - Append the new comment to the comments list:
    ```erb
    <%= turbo_stream.append "comments" do %>
      <%= render @comment %>
    <% end %>
    ```
- Comment: explain Turbo Streams (append/prepend/replace/remove actions), how this differs from traditional full-page redirect, and why this is a core Rails 8 pattern (not "real-time" — it's a standard HTTP response in Turbo Stream format)

**Step 5.5: Define routes**
- File: `config/routes.rb`
  - `root "posts#index"`
  - `resources :posts, only: [:index, :show], param: :slug do`
  - `  resources :comments, only: [:create]`
  - `end`
  - Comment: explain RESTful routing, `param: :slug` (use slug instead of id in URL), nested resources, `rails routes` command

**Step 5.6: Create public views**
- File: `app/views/posts/index.html.erb` — post cards with title, excerpt, author, categories, date, pagination via `pagy_nav`
- File: `app/views/posts/show.html.erb` — full post with featured image (if attached), categories, comments list wrapped in `turbo_frame_tag "comments"`, comment form
- File: `app/views/posts/_post_card.html.erb` — partial for post cards
- File: `app/views/comments/_form.html.erb` — comment form partial using `form_with(model: [@post, Comment.new])`
- File: `app/views/comments/_comment.html.erb` — single comment partial with author, date, body
- All views use Tailwind CSS for styling
- Comment: explain partials, ERB syntax, `render collection:`, view helpers, `form_with`, Turbo Frame tag

**Step 5.7: Create layout**
- File: `app/views/layouts/application.html.erb`
  - Navigation bar with logo, links, conditional auth UI:
    - Signed in: user name + `button_to "Sign out", destroy_user_session_path, method: :delete`
    - Signed out: `link_to "Sign in"` + `link_to "Sign up"`
  - Flash messages (notice, alert) styled with Tailwind
  - Footer
  - Tailwind responsive layout
  - Comment: explain layouts, `yield`, `content_for`, Turbo Drive (automatic page navigation without full reload), why `button_to` for sign-out

**Step 5.8: Write request specs**
- File: `spec/requests/posts_spec.rb` — index (published only, pagination, N+1 check), show (by slug, includes comments, 404 for draft)
- File: `spec/requests/comments_spec.rb` — create (authenticated user, Turbo Stream response), reject (unauthenticated → redirect to sign in)
- Comment: explain request specs vs controller specs (Rails 5+ preference), how to test Turbo Stream responses

**Verification:** Public blog page renders published posts with Tailwind styling, individual posts show with comments, comment form submits via Turbo Stream (new comment appears without page reload), unauthenticated users redirected to sign in

---

### Wave 6: Admin Panel (AC-5, AC-6, AC-7, AC-12)

**Goal:** Admin namespace with full CRUD and Pundit authorization

**Step 6.1: Install Pundit**
- Add `pundit` to Gemfile, run: `docker compose exec web bundle install`
- Run: `docker compose exec web rails generate pundit:install`
- Include `Pundit::Authorization` in `Admin::BaseController` only (NOT in `ApplicationController` — this prevents public and API controllers from requiring authorization)
- Comment: explain policy-based authorization vs role-based, Pundit's naming convention (PostPolicy for Post model), why Pundit is scoped to admin namespace only

**Step 6.2: Create Pundit policies**
- File: `app/policies/application_policy.rb` — base policy (deny by default for all actions)
- File: `app/policies/post_policy.rb`:
  - `index?`, `show?`: true (admin can see all)
  - `create?`, `new?`, `update?`, `edit?`: `user.admin?`
  - `destroy?`: `user.admin?`
  - `publish?`, `unpublish?`: `user.admin?`
  - `Scope`: admin sees all posts; readers see published only
- File: `app/policies/category_policy.rb` — all actions require `user.admin?`
- File: `app/policies/comment_policy.rb`:
  - `create?`: `user.present?` (any authenticated user)
  - `destroy?`: `user.admin?` (only admin can moderate)
- Comment: explain policy resolution (how Pundit finds the right policy), Scope class for index filtering, `authorize` and `policy_scope` methods

**Step 6.3: Create Admin::BaseController**
- File: `app/controllers/admin/base_controller.rb`
  ```ruby
  # The Admin::BaseController serves as the base class for all admin controllers.
  # It enforces authentication (via Devise) and authorization (admin role check)
  # before any admin action can execute. This is the "guard at the gate" pattern.
  class Admin::BaseController < ApplicationController
    include Pundit::Authorization

    before_action :authenticate_user!
    before_action :require_admin!

    layout "admin"

    rescue_from Pundit::NotAuthorizedError, with: :handle_unauthorized

    private

    # Checks if the current user has the admin role.
    # This is a simple role-based check that works alongside Pundit's
    # policy-based authorization. Pundit handles "can this user do this action?"
    # while require_admin! handles "should this user be in the admin area at all?"
    def require_admin!
      redirect_to root_path, alert: "You are not authorized to access the admin area." unless current_user&.admin?
    end

    def handle_unauthorized
      redirect_to admin_root_path, alert: "You are not authorized to perform this action."
    end
  end
  ```
- Comment: explain controller inheritance, namespace isolation, `before_action` chain (authenticate first, then authorize), `rescue_from` for graceful error handling

**Step 6.4: Create Admin::PostsController**
- File: `app/controllers/admin/posts_controller.rb`
  - Inherits from `Admin::BaseController`
  - Full CRUD: index (all posts, not just published), new, create, edit, update, destroy
  - `publish` and `unpublish` custom member actions (set status + published_at timestamp)
  - Strong params: `post_params` permitting `title, body, status, category_ids: [], featured_image`
  - Use `authorize @post` in each action
  - Comment: explain strong parameters (mass assignment protection), custom member routes, `authorize` call placement

**Step 6.5: Create Admin::CategoriesController**
- File: `app/controllers/admin/categories_controller.rb`
  - Inherits from `Admin::BaseController`
  - Full CRUD
  - Use `authorize @category` in each action
  - Comment: explain the standard Rails CRUD controller pattern, `form_with` model binding

**Step 6.6: Create Admin::CommentsController**
- File: `app/controllers/admin/comments_controller.rb`
  - Inherits from `Admin::BaseController`
  - Index (all comments with post and user info), destroy (moderation)
  - Use `authorize @comment` in each action
  - Comment: explain moderation patterns, `includes(:user, :post)` for eager loading in index

**Step 6.7: Define admin routes**
- File: `config/routes.rb`
  ```ruby
  namespace :admin do
    root "posts#index"  # Admin dashboard is the posts list
    resources :posts do
      member do
        patch :publish
        patch :unpublish
      end
    end
    resources :categories
    resources :comments, only: [:index, :destroy]
  end
  ```
  - Comment: explain namespaced routing (generates `/admin/posts`, etc.), member vs collection routes, `admin_root_path`

**Step 6.8: Create admin views**
- File: `app/views/layouts/admin.html.erb` — admin-specific layout with sidebar navigation (Posts, Categories, Comments links), user info, sign-out button
- Files: `app/views/admin/posts/` — index (table with title, status badge, author, date, actions), new, edit, _form (with category checkboxes via `collection_check_boxes`, image upload via `file_field`, status select)
- Files: `app/views/admin/categories/` — index (table), new, edit, _form
- Files: `app/views/admin/comments/` — index (table with comment body, post title, author, delete button)
- All views use Tailwind CSS
- Comment: explain `form_with(model: [:admin, @post])` for namespaced forms, `collection_check_boxes` for many-to-many, `file_field` for uploads, conditional rendering

**Step 6.9: Write policy specs + request specs**
- File: `spec/policies/post_policy_spec.rb` — test all actions for admin vs reader
- File: `spec/policies/category_policy_spec.rb` — test admin-only access
- File: `spec/policies/comment_policy_spec.rb` — test create (any user) vs destroy (admin only)
- File: `spec/requests/admin/posts_spec.rb` — CRUD as admin (success), CRUD as reader (redirect), publish/unpublish actions
- File: `spec/requests/admin/categories_spec.rb` — CRUD as admin, reject as reader
- File: `spec/requests/admin/comments_spec.rb` — index + destroy as admin, reject as reader
- Comment: explain policy spec patterns (using `Pundit::PolicyFinder`), Devise test helpers (`sign_in user`)

**Verification:** Admin can CRUD posts/categories/comments, publish/unpublish posts, non-admin gets redirected to root, Pundit policies enforced, all policy + request specs pass

---

### Wave 7: Active Storage Image Display & Validation (AC-9)

**Goal:** Featured image display and validation on posts. Note: Active Storage is already installed and configured by `rails new` — this wave focuses on the view integration, image processing, and validation.

**Step 7.1: Verify Active Storage setup**
- Confirm Active Storage tables exist: `docker compose exec web rails db:migrate:status` (should show `active_storage_*` tables as `up`)
- Confirm `image_processing` gem is in Gemfile (Rails 8 includes it by default)
- Confirm `libvips` is installed in Dockerfile (added in Step 1.2)
- File: `config/storage.yml` — verify `local` service is configured (Rails default)
- File: `config/environments/development.rb` — verify `config.active_storage.service = :local`
- Comment: explain Active Storage architecture (blobs table stores metadata, attachments table is polymorphic join, variant_records caches processed versions), storage backends (local, S3, GCS, Azure)

**Step 7.2: Add image display to views**
- Update `app/views/posts/show.html.erb`:
  ```erb
  <% if @post.featured_image.attached? %>
    <%= image_tag @post.featured_image.variant(resize_to_limit: [800, 600]),
                  class: "rounded-lg w-full object-cover" %>
  <% end %>
  ```
- Update `app/views/posts/_post_card.html.erb` — thumbnail variant: `variant(resize_to_limit: [400, 300])`
- Update admin form (`app/views/admin/posts/_form.html.erb`) — `file_field :featured_image`, show current image if attached with remove option
- Comment: explain `image_tag`, `variant(resize_to_limit:)`, lazy vs eager variant generation, `attached?` check

**Step 7.3: Add validation**
- File: `app/models/post.rb` — add Active Storage validations:
  ```ruby
  validates :featured_image,
    content_type: ['image/png', 'image/jpeg', 'image/webp'],
    size: { less_than: 5.megabytes }
  ```
- Comment: explain Active Storage validations (built into Rails 7+), content_type validation for security, file size limits

**Step 7.4: Write specs**
- File: `spec/models/post_spec.rb` — add attachment specs:
  - Test: image attaches successfully, validates content type (reject PDF), validates file size (reject >5MB)
  - Use factory trait `:with_image` defined in Wave 4
- Comment: explain `fixture_file_upload`, testing attachments, testing validations on attachments

**Verification:** Admin can upload images to posts, images display on public blog with correct sizing (800x600 show, 400x300 card), invalid files rejected with error message

---

### Wave 8: REST JSON API (AC-13)

**Goal:** Versioned API namespace for posts and comments

**Step 8.1: Create API base controller**
- File: `app/controllers/api/v1/base_controller.rb`
  ```ruby
  # API controllers inherit from ApplicationController but skip browser-specific
  # features. An alternative approach is inheriting from ActionController::API
  # for a lighter controller, but inheriting from ApplicationController gives
  # access to all middleware (useful for a hybrid web+API app).
  class Api::V1::BaseController < ApplicationController
    skip_before_action :verify_authenticity_token  # APIs use token auth, not CSRF
    before_action :set_json_format

    rescue_from ActiveRecord::RecordNotFound do |e|
      render json: { error: e.message }, status: :not_found
    end

    private

    # Force JSON format for all API responses.
    # This ensures controllers render JSON even without .json extension.
    def set_json_format
      request.format = :json
    end
  end
  ```
  - Comment: explain API vs web controllers, CSRF protection difference (APIs use token auth instead), API versioning strategy, content negotiation, `rescue_from` for consistent error responses

**Step 8.2: Create API PostsController**
- File: `app/controllers/api/v1/posts_controller.rb`
  - `index`: published posts with pagination (pagy), JSON response
  - `show`: single post by slug with comments
  - Use `as_json` with `include` and `only` for response shaping:
    ```ruby
    render json: @posts.as_json(
      only: [:title, :slug, :body, :status, :published_at, :created_at],
      include: {
        user: { only: [:name] },
        categories: { only: [:name, :slug] }
      }
    )
    ```
  - Comment: explain `render json:`, `as_json` customization vs dedicated serializers (jbuilder, jsonapi-serializer), pagination metadata in API responses

**Step 8.3: Create API CommentsController**
- File: `app/controllers/api/v1/comments_controller.rb`
  - `index`: comments for a specific post, ordered by recent
  - Comment: explain nested API resources, JSON response structure

**Step 8.4: Define API routes**
- File: `config/routes.rb`
  ```ruby
  namespace :api, defaults: { format: :json } do
    namespace :v1 do
      resources :posts, only: [:index, :show], param: :slug do
        resources :comments, only: [:index]
      end
    end
  end
  ```
  - Comment: explain API versioning via namespaces, `defaults: { format: :json }` (forces JSON format at route level), how this coexists with the web routes

**Step 8.5: Write API request specs**
- File: `spec/requests/api/v1/posts_spec.rb`:
  - Test: JSON response format (`expect(response.content_type).to include('application/json')`), pagination, published-only filter, 404 for non-existent slug
- File: `spec/requests/api/v1/comments_spec.rb`:
  - Test: nested under post, correct comment data in response
- Comment: explain API testing patterns, `JSON.parse(response.body)`, status code assertions

**Verification:** `curl http://localhost:3000/api/v1/posts` returns JSON array of published posts, `curl http://localhost:3000/api/v1/posts/:slug` returns post with comments, all API request specs pass

---

### Wave 9: Seeds, CI, & Documentation (AC-16, AC-17, AC-18, AC-19)

**Goal:** Seed data, GitHub Actions, commented code, architecture README

**Step 9.1: Create seed data**
- File: `db/seeds.rb`
  - Create admin user (`find_or_create_by` for idempotency): `admin@example.com` / `password123`
  - Create reader user: `reader@example.com` / `password123`
  - Create 6 categories (Technology, Ruby, Rails, Web Development, Tutorial, Opinion)
  - Create 15 posts (10 published, 5 draft) with:
    - Random categories (2-3 per post)
    - 3-5 comments each (from reader user)
    - Published posts have `published_at` set to random dates in the past month
  - Use Faker for realistic content
  - Include a sample image file at `db/seeds/sample_blog_image.jpg` (a simple placeholder)
  - Comment: explain seeds, `find_or_create_by` for idempotency (safe to run multiple times), why seeds are useful for development and onboarding

**Step 9.2: Create GitHub Actions workflow**
- File: `.github/workflows/ci.yml`
  ```yaml
  name: CI
  on: [push, pull_request]
  jobs:
    test:
      runs-on: ubuntu-latest
      services:
        postgres:
          image: postgres:16
          env:
            POSTGRES_PASSWORD: password
          ports: ['5432:5432']
          options: >-
            --health-cmd pg_isready
            --health-interval 10s
            --health-timeout 5s
            --health-retries 5
      env:
        DATABASE_URL: postgres://postgres:password@localhost:5432/ruby_crud_test
        RAILS_ENV: test
      steps:
        - uses: actions/checkout@v4
        - uses: ruby/setup-ruby@v1
          with:
            ruby-version: '3.3'
            bundler-cache: true
        - run: bundle exec rails db:create db:schema:load
        - run: bundle exec rspec
        - run: bundle exec rubocop
  ```
  - Comment: explain CI pipeline (runs on every push/PR), service containers (PostgreSQL in CI), why CI runs without Docker (faster, GitHub Actions has native Ruby support), `bundler-cache: true` for speed
  - Note in README: Development uses Docker Compose; CI uses native GitHub Actions services (both approaches are valid and common in production teams)

**Step 9.3: Review and add code comments**
- Pass through all files and add educational comments explaining:
  - **MVC request lifecycle**: How a request flows from browser → routes → controller → model → view → response
  - **Rails conventions**: CoC (Convention over Configuration), DRY (Don't Repeat Yourself)
  - **ActiveRecord patterns**: associations, validations, scopes, callbacks, enum, migrations
  - **Routing**: RESTful, nested, namespaced, custom member/collection routes
  - **Devise**: authentication flow, modules, configuration, Turbo compatibility
  - **Pundit**: policy-based authorization, policy resolution, scopes
  - **Active Storage**: architecture, variants, storage backends
  - **Hotwire/Turbo**: Turbo Drive (default), Turbo Frames, Turbo Streams
  - **Testing**: RSpec philosophy (describe/context/it), request specs, model specs, policy specs, factories

**Step 9.4: Write architecture README**
- File: `README.md`
  - Project overview and learning purpose
  - Quick start: `docker compose up` → visit localhost:3000
  - Default credentials (admin/reader from seeds)
  - Project structure walkthrough (what each directory does, with file tree)
  - Key Rails concepts:
    - MVC architecture with diagram
    - Request lifecycle
    - ActiveRecord and database migrations
    - Routing (RESTful conventions)
    - Asset pipeline (Import Maps, Tailwind CSS v4)
  - Gem choices and why each was selected
  - Skipped Rails 8 defaults: Solid Queue, Solid Cache, Solid Cable (explain what they are and when you'd use them)
  - Testing guide (how to run specs, what's covered)
  - API documentation (endpoints, example responses)
  - Common Rails commands reference (`rails console`, `rails routes`, `rails db:migrate`, etc.)
  - Docker commands reference

**Verification:** `docker compose exec web rails db:seed` populates data without errors, blog has visible posts/comments, GitHub Actions CI passes on push, README is comprehensive and accurate

---

## Risks and Mitigations

| Risk | Impact | Mitigation |
|------|--------|------------|
| Docker bootstrap Gemfile chicken-and-egg | Cannot start project | Two-phase bootstrap: minimal Dockerfile.bootstrap for `rails new`, then real Dockerfile (Step 1.1) |
| `rails new` overwriting custom files | Lost Dockerfile | Use `--skip-docker` flag to prevent Rails from generating its own Dockerfile (Step 1.1) |
| Rails 8 Solid Queue/Cache/Cable defaults | Unexpected gems and config | Use `--skip-solid` flag; explain what was skipped in README (Step 1.1, 9.4) |
| Devise + Turbo/Hotwire sign-out | Sign-out link doesn't work | Use `button_to` with `method: :delete` (not `link_to`); set `navigational_formats` (Steps 3.1, 3.5) |
| Tailwind CSS not compiling in Docker | Unstyled pages | Use `Procfile.dev` with `bin/dev` to run Tailwind watcher alongside Rails server (Step 1.7) |
| Active Storage requires libvips in Docker | Image processing fails | Include `libvips` in Dockerfile build deps (Step 1.2) |
| Tailwind CSS v4 configuration model | Wrong config approach | Tailwind v4 uses CSS-based config via `@theme` in `application.tailwind.css`, not `tailwind.config.js` (auto-configured by `rails new --css=tailwind`) |
| Pundit in ApplicationController breaks public routes | Authorization errors on public pages | Include `Pundit::Authorization` only in `Admin::BaseController`, not ApplicationController (Step 6.1) |
| RSpec + Devise integration | Auth not available in specs | Add `config.include Devise::Test::IntegrationHelpers, type: :request` to `rails_helper.rb` (Step 2.2) |
| Docker volume permissions on Linux/macOS | File ownership conflicts or slow I/O | Use `chown` in Dockerfile; note macOS Docker Desktop volume sync behavior in README |
| PostgreSQL not ready when Rails starts | Connection refused errors | Use `depends_on` with `condition: service_healthy` and `pg_isready` health check (Step 1.3) |
| Import Maps vs bundled JS | No npm ecosystem access | Accept this tradeoff; Stimulus + Turbo cover needs; note in README |

## Verification Steps

1. **Wave 1:** `docker compose up` → Rails welcome page at localhost:3000, Tailwind CSS compiling, PostgreSQL connected
2. **Wave 2:** `docker compose exec web bundle exec rspec` → 0 examples, 0 failures; `bundle exec rubocop` → 0 offenses
3. **Wave 3:** Sign up → sign in → sign out (via button) flow works; User model specs pass; Devise views rendered with Tailwind
4. **Wave 4:** `rails console` → create Post with categories and comments; all model specs pass; `has_one_attached` works
5. **Wave 5:** Public blog shows published posts → click post → see comments → submit comment via Turbo Stream (no page reload); request specs pass
6. **Wave 6:** Admin login → CRUD posts/categories/comments → publish/unpublish → non-admin redirected; policy + request specs pass
7. **Wave 7:** Admin uploads image → image appears on public post page with variants (800x600, 400x300); attachment specs pass
8. **Wave 8:** `curl localhost:3000/api/v1/posts` returns JSON; `curl localhost:3000/api/v1/posts/:slug` returns post with comments; API specs pass
9. **Wave 9:** `rails db:seed` → sample data visible; GitHub Actions green; README readable and accurate; all code has educational comments

## File Manifest

```
ruby-crud/
├── Dockerfile
├── Dockerfile.bootstrap          # Temporary, deleted after rails new
├── docker-compose.yml
├── .dockerignore
├── .env.example
├── .gitignore
├── Gemfile
├── Gemfile.lock
├── Procfile.dev
├── .rubocop.yml
├── .rspec
├── .github/
│   └── workflows/
│       └── ci.yml
├── README.md
├── bin/
│   └── dev
├── config/
│   ├── database.yml
│   ├── routes.rb
│   ├── storage.yml
│   └── initializers/
│       └── devise.rb
├── db/
│   ├── seeds.rb
│   ├── seeds/
│   │   └── sample_blog_image.jpg
│   └── migrate/
│       ├── *_create_active_storage_tables.rb  (auto-generated by rails new)
│       ├── *_devise_create_users.rb
│       ├── *_create_posts.rb
│       ├── *_create_categories.rb
│       ├── *_create_categorizations.rb
│       └── *_create_comments.rb
├── app/
│   ├── models/
│   │   ├── user.rb
│   │   ├── post.rb
│   │   ├── comment.rb
│   │   ├── category.rb
│   │   └── categorization.rb
│   ├── controllers/
│   │   ├── application_controller.rb
│   │   ├── posts_controller.rb
│   │   ├── comments_controller.rb
│   │   ├── admin/
│   │   │   ├── base_controller.rb        # Includes Pundit::Authorization
│   │   │   ├── posts_controller.rb
│   │   │   ├── categories_controller.rb
│   │   │   └── comments_controller.rb
│   │   └── api/
│   │       └── v1/
│   │           ├── base_controller.rb
│   │           ├── posts_controller.rb
│   │           └── comments_controller.rb
│   ├── policies/
│   │   ├── application_policy.rb
│   │   ├── post_policy.rb
│   │   ├── category_policy.rb
│   │   └── comment_policy.rb
│   └── views/
│       ├── layouts/
│       │   ├── application.html.erb
│       │   └── admin.html.erb
│       ├── posts/
│       │   ├── index.html.erb
│       │   ├── show.html.erb
│       │   └── _post_card.html.erb
│       ├── comments/
│       │   ├── _form.html.erb
│       │   ├── _comment.html.erb
│       │   └── create.turbo_stream.erb   # Turbo Stream response
│       ├── admin/
│       │   ├── posts/
│       │   │   ├── index.html.erb
│       │   │   ├── new.html.erb
│       │   │   ├── edit.html.erb
│       │   │   └── _form.html.erb
│       │   ├── categories/
│       │   │   ├── index.html.erb
│       │   │   ├── new.html.erb
│       │   │   ├── edit.html.erb
│       │   │   └── _form.html.erb
│       │   └── comments/
│       │       └── index.html.erb
│       └── devise/
│           └── (generated views — styled with Tailwind)
├── spec/
│   ├── spec_helper.rb
│   ├── rails_helper.rb
│   ├── fixtures/
│   │   └── files/
│   │       └── test_image.jpg
│   ├── factories/
│   │   ├── users.rb
│   │   ├── posts.rb
│   │   ├── categories.rb
│   │   ├── categorizations.rb
│   │   └── comments.rb
│   ├── models/
│   │   ├── user_spec.rb
│   │   ├── post_spec.rb
│   │   ├── category_spec.rb
│   │   ├── categorization_spec.rb
│   │   └── comment_spec.rb
│   ├── policies/
│   │   ├── post_policy_spec.rb
│   │   ├── category_policy_spec.rb
│   │   └── comment_policy_spec.rb
│   └── requests/
│       ├── posts_spec.rb
│       ├── comments_spec.rb
│       ├── admin/
│       │   ├── posts_spec.rb
│       │   ├── categories_spec.rb
│       │   └── comments_spec.rb
│       └── api/
│           └── v1/
│               ├── posts_spec.rb
│               └── comments_spec.rb
└── .omc/
    └── specs/
        └── deep-interview-rails-blog.md
```

## ADR: Architectural Decision Record

### Decision
Build a Docker-first Rails 8 blog application using a two-phase bootstrap approach, with Devise/Pundit for auth, RSpec for testing, and a Turbo Stream example for modern Rails patterns.

### Drivers
1. User requires Docker-first development ("everything via Docker")
2. Primary goal is learning Rails architecture, not shipping a product
3. Industry-standard tooling requested (popular stack)

### Alternatives Considered
1. **Local Ruby + Dockerize after** — Faster initial setup, but contradicts Docker-first requirement and introduces environment drift risk
2. **Use ActiveAdmin/Administrate for admin panel** — Faster to build, but hides Rails patterns behind gem abstractions, reducing learning value
3. **Minitest instead of RSpec** — Rails default and simpler, but RSpec is more widely used in industry and teaches more expressive testing patterns
4. **Include Solid Queue/Cache/Cable** — More "production-realistic", but orthogonal to blog domain and adds complexity that doesn't teach blog-relevant architecture

### Why Chosen
Option A (Docker-first with two-phase bootstrap) directly satisfies the user's requirement while avoiding the Gemfile chicken-and-egg problem. Custom admin panel over gems maximizes learning. RSpec over Minitest matches industry standard. Skipping Solid trifecta keeps focus on blog domain architecture without distraction.

### Consequences
- Slightly slower feedback loop (Docker exec for every command)
- Two-phase bootstrap requires understanding Docker concepts before Rails concepts
- `--skip-solid` means the project doesn't cover Rails 8's new job/cache/cable defaults (mitigated by README documentation)
- No system/integration specs with Capybara (could be added later as Wave 10)

### Follow-ups
- Consider adding Capybara system specs in a future wave for full-stack testing education
- Consider adding Stimulus controllers for interactive UI behaviors
- Document how to add Solid Queue when the learner is ready for background jobs

---

## Revision Changelog

### Revision 3 (2026-05-29) — Final consensus

**Fix from Critic iteration 2:**
- Moved `Devise::Test::IntegrationHelpers` include from Wave 2 (Step 2.2) to Wave 3 (Step 3.1) to eliminate forward reference — Wave 2 now has a note explaining the deferral (Principle #3 compliance)

### Revision 2 (2026-05-29)

**Critical fixes (from Architect + Critic):**
- Fixed Docker bootstrap chicken-and-egg: Added two-phase bootstrap with `Dockerfile.bootstrap` for `rails new`, then real Dockerfile (Step 1.1)
- Added `--skip-docker` to `rails new` to prevent overwriting custom Dockerfile
- Added `--skip-solid` to `rails new` to handle Rails 8 Solid Queue/Cache/Cable defaults

**Major fixes:**
- Removed `database_cleaner` reference — using RSpec's built-in transaction strategy instead (Step 2.2)
- Defined `require_admin!` method with full implementation in `Admin::BaseController` (Step 6.3)
- Added `bin/dev` / `Procfile.dev` for Tailwind CSS watch process in Docker (Step 1.7)
- Moved `Pundit::Authorization` include from `ApplicationController` to `Admin::BaseController` only (Step 6.1)
- Added `.env.example` and environment variable management (Step 1.4)
- Added `database.yml` Docker configuration with `DATABASE_URL` (Step 1.6)
- Added Docker Compose health checks for PostgreSQL (Step 1.3)

**Minor fixes:**
- Fixed Tailwind v4 config reference (CSS-based `@theme`, not `tailwind.config.js`)
- Added Devise sign-out `button_to` pattern for Rails 8 + Turbo (Step 3.5)
- Removed redundant Active Storage install in Wave 7 — now verifies existing setup instead
- Added `rails generate devise:views` step for Tailwind customization (Step 3.2)
- Added `set_json_format` method definition in API base controller (Step 8.1)
- Added `rubocop-factory_bot` to RuboCop config (Step 2.1)
- Added Devise `action_mailer.default_url_options` config (Step 3.1)
- Added factory trait for Post with `featured_image` attachment (Step 4.6)
- Added Turbo Stream example for comment creation (Steps 5.3, 5.4)
- Added Faker usage in factories (Steps 3.6, 4.6)
- Updated file manifest to include `Procfile.dev`, `.env.example`, `create.turbo_stream.erb`, `spec/fixtures/`, `bin/dev`
- Added ADR section
