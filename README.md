# Rails Blog — Architecture Learning Project

A fully-featured Ruby on Rails 8 blog application built as an educational project to understand production-ready Rails architecture. Every architectural decision is documented with inline comments explaining **why**, not just **what**.

## What This Demonstrates

- **MVC architecture** — models, views, controllers with clear responsibilities
- **Authentication** — Devise for user sessions and registration
- **Authorization** — Pundit policy-based access control for admin areas
- **Pagination** — Pagy for efficient database pagination
- **Active Storage** — file uploads with image resizing variants
- **Hotwire / Turbo** — comment creation without full page reloads
- **REST JSON API** — versioned read-only API (v1) with JSON responses
- **Testing** — RSpec request/model specs, FactoryBot, Shoulda Matchers
- **Linting** — RuboCop with Rails/RSpec/FactoryBot/Performance cops
- **CI/CD** — GitHub Actions with Postgres service, RSpec, RuboCop, Brakeman
- **Docker** — fully containerised development environment (no local Ruby needed)

---

## Quick Start

### Prerequisites

- Docker Desktop (or Docker Engine + Compose)
- That's it — no Ruby, no Node, no Postgres required locally

### Setup

```bash
# 1. Clone the repository
git clone <repo-url>
cd ruby-crud

# 2. Copy environment variables
cp .env.example .env

# 3. Build the Docker image
docker compose build

# 4. Start services (Postgres + Rails)
docker compose up -d

# 5. Create and set up the database
docker compose exec web bundle exec rails db:create db:schema:load

# 6. Load seed data (demo users, posts, categories)
docker compose exec web bundle exec rails db:seed

# 7. Open the app
open http://localhost:3000
```

### Default Login Credentials

| Role   | Email                 | Password    |
|--------|-----------------------|-------------|
| Admin  | admin@example.com     | password123 |
| Reader | reader@example.com    | password123 |

The **admin** user can access `/admin` to manage posts, categories, and moderate comments.
The **reader** user can browse the public blog and leave comments.

---

## Project Structure

```
ruby-crud/
├── app/
│   ├── controllers/
│   │   ├── application_controller.rb    # Base: Pagy::Method, allow_browser
│   │   ├── posts_controller.rb          # Public blog (index, show)
│   │   ├── comments_controller.rb       # Public comment creation (Turbo Stream)
│   │   ├── admin/
│   │   │   ├── base_controller.rb       # Admin base: Pundit, require_admin!
│   │   │   ├── posts_controller.rb      # Admin CRUD + publish/unpublish
│   │   │   ├── categories_controller.rb # Admin category CRUD
│   │   │   └── comments_controller.rb   # Admin comment moderation
│   │   └── api/
│   │       └── v1/
│   │           ├── base_controller.rb   # API base: JSON errors, no sessions
│   │           ├── posts_controller.rb  # GET /api/v1/posts, /api/v1/posts/:slug
│   │           └── comments_controller.rb # GET /api/v1/posts/:slug/comments
│   ├── models/
│   │   ├── user.rb           # Devise auth, role enum (reader/admin)
│   │   ├── post.rb           # Status enum, slug callback, Active Storage
│   │   ├── category.rb       # Slug callback, has_many posts through categorizations
│   │   ├── categorization.rb # Join model for posts <-> categories
│   │   └── comment.rb        # belongs_to user + post, body validation
│   ├── views/
│   │   ├── layouts/
│   │   │   ├── application.html.erb  # Public layout (nav, flash, footer)
│   │   │   └── admin.html.erb        # Admin layout (sidebar navigation)
│   │   ├── posts/
│   │   │   ├── index.html.erb        # Post grid with pagination
│   │   │   ├── show.html.erb         # Single post with comments
│   │   │   └── _post.html.erb        # Post card partial
│   │   ├── comments/
│   │   │   ├── _comment.html.erb     # Single comment partial
│   │   │   ├── _form.html.erb        # Comment submission form
│   │   │   └── create.turbo_stream.erb # Turbo Stream: append comment
│   │   └── admin/                    # Admin CRUD views (index, show, new, edit)
│   ├── policies/
│   │   ├── application_policy.rb  # Pundit base policy (deny-by-default)
│   │   ├── post_policy.rb         # Admin-only create/update/destroy
│   │   ├── category_policy.rb     # Admin-only management
│   │   └── comment_policy.rb      # Admin-only destroy
│   └── helpers/
│       └── application_helper.rb  # Available in all views
├── spec/
│   ├── models/                    # Unit tests for models
│   ├── requests/                  # Integration tests (full HTTP cycle)
│   │   ├── posts_spec.rb
│   │   ├── comments_spec.rb
│   │   └── api/v1/
│   └── factories/                 # FactoryBot factories for test data
├── config/
│   ├── routes.rb              # All routes: public, admin, and API
│   └── environments/
│       └── test.rb            # Test-specific config (hosts, browser check)
├── db/
│   ├── migrate/               # Database migrations
│   ├── schema.rb              # Current schema state (auto-generated)
│   └── seeds.rb               # Idempotent seed data
├── .github/
│   └── workflows/
│       └── ci.yml             # GitHub Actions CI (test + lint + security)
├── Dockerfile                 # Multi-stage production image
├── docker-compose.yml         # Development services (web + db)
└── .rubocop.yml               # RuboCop configuration
```

---

## Key Rails Concepts

### MVC (Model-View-Controller)

Rails enforces separation of concerns through the MVC pattern:

```
Browser request
      |
  Router (config/routes.rb)     — "Which controller handles this URL?"
      |
  Controller (app/controllers/) — "Fetch data, set @instance_variables"
      |
  Model (app/models/)           — "Query DB, validate, associate"
      |
  View (app/views/)             — "Render HTML using @instance_variables"
      |
Browser response
```

### ActiveRecord

Rails models inherit from `ApplicationRecord < ActiveRecord::Base`. Each model class maps to a database table:

- `Post` → `posts` table
- `User` → `users` table
- `Categorization` → `categorizations` table (join model)

Associations are declared in Ruby and ActiveRecord generates the SQL:

```ruby
# app/models/post.rb
has_many :categorizations, dependent: :destroy
has_many :categories, through: :categorizations  # many-to-many via join table
```

### Routing

All routes are defined once in `config/routes.rb`. The file uses three namespaces:

| Namespace | URL prefix | Controller path           | Purpose         |
|-----------|------------|---------------------------|-----------------|
| (none)    | `/`        | `app/controllers/`        | Public blog     |
| `admin`   | `/admin`   | `app/controllers/admin/`  | Admin panel     |
| `api/v1`  | `/api/v1`  | `app/controllers/api/v1/` | REST JSON API   |

### Asset Pipeline

This app uses **Propshaft** (Rails 8 default) with:
- **Import maps** for JavaScript (no Node/webpack required)
- **Tailwind CSS** via `tailwindcss-rails` gem (compiled by the gem, not Node)

---

## Gem Choices and Rationale

| Gem | Category | Why chosen |
|-----|----------|------------|
| `devise` | Authentication | Industry standard, ~50M downloads. Sessions, registration, password recovery out of the box. |
| `pundit` | Authorization | Policy objects are plain Ruby classes — easy to test and reason about. Explicit `authorize` calls make security audits easier. |
| `pagy` | Pagination | Fastest pagination gem. v43+ API: include `Pagy::Method` in controllers, call `@pagy.series_nav` in views. |
| `image_processing` | Image resizing | Required by Active Storage variants (uses libvips for performance). |
| `rspec-rails` | Testing | More expressive than Minitest. `describe/context/it` reads like documentation. |
| `factory_bot_rails` | Test data | Dynamic factories with traits vs static fixture YAML files. |
| `shoulda-matchers` | Matchers | One-liner model tests: `it { is_expected.to validate_presence_of(:title) }`. |
| `faker` | Fake data | Realistic content for factories and seeds. |
| `rubocop` + plugins | Code style | Enforces consistent style across the team. |
| `brakeman` | Security | Static analysis for common Rails CVEs. |
| `foreman` | Process manager | Runs Rails server + Tailwind watcher together via `Procfile.dev`. |

---

## Skipped Rails 8 Defaults

Rails 8 ships with the "Solid trifecta" — three gems that use the SQL database for features that previously required Redis/external services. These are **excluded** to keep the stack focused on Rails architecture patterns:

| Skipped | What it does | Why skipped |
|---------|-------------|-------------|
| `solid_queue` | Background jobs via SQL instead of Redis | No background processing in this project |
| `solid_cache` | Rails.cache via SQL instead of Memcached | Using null cache store for simplicity |
| `solid_cable` | ActionCable (WebSockets) via SQL instead of Redis | Using Turbo Streams over HTTP instead |
| `sqlite3` | SQLite adapter | Using PostgreSQL for production-realistic setup |
| System tests | Capybara + browser | Request specs provide sufficient coverage |

These gems are excellent for production — they reduce operational complexity by removing Redis as a dependency. This project skips them to stay focused on core Rails patterns.

---

## Testing Guide

### Run All Tests

```bash
docker compose exec web bundle exec rspec
```

### Run Specific Tests

```bash
# Model specs only
docker compose exec web bundle exec rspec spec/models/

# Request specs only
docker compose exec web bundle exec rspec spec/requests/

# Single file
docker compose exec web bundle exec rspec spec/models/post_spec.rb

# Single example by line number
docker compose exec web bundle exec rspec spec/models/post_spec.rb:42

# Documentation format (shows test names)
docker compose exec web bundle exec rspec --format documentation
```

### Testing Philosophy

**Model specs** (`spec/models/`) — unit tests. Fast, no HTTP. Test validations, scopes, callbacks, associations. Use Shoulda Matchers for concise one-liners.

**Request specs** (`spec/requests/`) — integration tests. Full HTTP through the middleware stack. Test routing + controller + view together. Use `sign_in user` (Devise test helper) for authenticated requests.

**Factories** (`spec/factories/`) — test data. Traits allow variations:
- `create(:post, :published)` — published post
- `create(:post, :draft)` — draft post
- `create(:post, :with_image)` — post with Active Storage attachment
- `create(:user, :admin)` — admin user

---

## REST API Reference

The JSON API at `/api/v1/` is **read-only** and requires no authentication.

### Endpoints

| Method | URL | Description |
|--------|-----|-------------|
| `GET` | `/api/v1/posts` | Paginated list of published posts |
| `GET` | `/api/v1/posts/:slug` | Single post with comments |
| `GET` | `/api/v1/posts/:slug/comments` | Comments for a specific post |

### Example Request

```bash
curl http://localhost:3000/api/v1/posts
```

```json
{
  "posts": [
    {
      "title": "Getting Started with Ruby on Rails 8",
      "slug": "getting-started-with-ruby-on-rails-8",
      "body": "...",
      "published_at": "2026-05-01T10:00:00.000Z",
      "user": { "name": "Admin User" },
      "categories": [{ "name": "Rails", "slug": "rails" }]
    }
  ],
  "pagination": {
    "count": 10,
    "page": 1,
    "items": 10,
    "pages": 1
  }
}
```

---

## Docker Commands Reference

```bash
# Start services
docker compose up -d

# View logs
docker compose logs -f web
docker compose logs -f db

# Rails console
docker compose exec web bundle exec rails console

# Run migrations
docker compose exec web bundle exec rails db:migrate

# Reset and reseed database
docker compose exec web bundle exec rails db:schema:load db:seed

# Run tests
docker compose exec web bundle exec rspec

# Run linter
docker compose exec web bundle exec rubocop

# Install new gems after editing Gemfile
docker compose exec web bundle install

# Rebuild image after changing Dockerfile or Gemfile.lock
docker compose build

# Stop services
docker compose down

# Stop and remove volumes (resets database)
docker compose down -v
```

---

## Architecture Decisions

### Why PostgreSQL over SQLite?

PostgreSQL matches production deployments and has richer features (JSON columns, full-text search, `ILIKE`). SQLite is excellent with Rails 8 Solid Queue/Cache/Cable but using Postgres from the start avoids differences between development and production.

### Why Pundit over CanCanCan?

Pundit's policy objects are plain Ruby classes, making them easy to unit test individually. CanCanCan's Ability class works well for simple cases but can become complex in multi-role applications. Pundit's explicit `authorize` call makes it clear exactly where authorization is checked.

### Why Pagy over Kaminari?

Pagy is approximately 40x faster than Kaminari for large datasets because it avoids the `COUNT(*)` query that other paginators run by default. Note: Pagy v43+ has a different API — use `Pagy::Method` in controllers (not `Pagy::Backend`) and `@pagy.series_nav` in views (not `pagy_nav(@pagy)`).

### Why `has_many :through` over HABTM?

The explicit join model (`Categorization`) allows adding attributes to the relationship in the future (e.g., display order, created_at tracking) without a migration. It also makes the relationship queryable: `Categorization.where(post: post)`.

### Why Turbo Streams over full page reloads?

Comment creation uses a Turbo Stream response which appends the new comment to the DOM without a full page reload. This demonstrates the Hotwire paradigm: the server sends HTML fragments, not JSON — the browser doesn't need JavaScript to parse a response and re-render.
