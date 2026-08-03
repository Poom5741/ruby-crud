# Deep Interview Spec: Rails Blog — Architecture Learning Project

## Metadata
- Interview ID: rails-blog-2026-05-29
- Rounds: 8
- Final Ambiguity Score: 15%
- Type: greenfield
- Generated: 2026-05-29
- Threshold: 0.2 (20%)
- Threshold Source: default
- Initial Context Summarized: no
- Status: PASSED

## Clarity Breakdown
| Dimension | Score | Weight | Weighted |
|-----------|-------|--------|----------|
| Goal Clarity | 0.90 | 0.40 | 0.36 |
| Constraint Clarity | 0.85 | 0.30 | 0.255 |
| Success Criteria | 0.80 | 0.30 | 0.24 |
| **Total Clarity** | | | **0.855** |
| **Ambiguity** | | | **0.145** |

## Topology
| Component | Status | Description | Coverage / Deferral Note |
|-----------|--------|-------------|--------------------------|
| Rails Foundation & Architecture | active | Core Rails app setup — MVC, routing, ActiveRecord, Hotwire/Turbo, asset pipeline, conventions | Full coverage: MVC lifecycle, request routing, migrations, concerns, service objects |
| CRUD Feature(s) | active | Blog with posts, comments, categories — full CRUD demonstrating relationships, validations, and ActiveRecord patterns | Full coverage: public blog + admin panel, draft/published lifecycle, has_many/belongs_to/many-to-many |
| Popular Stack Integration | active | Production-ready tooling — auth, authorization, uploads, testing, CI/CD, Docker, linting | Full coverage: Devise, Pundit, Active Storage, RSpec, GitHub Actions, RuboCop, Docker Compose |

## Goal
Build a **blog application** using Ruby on Rails 8 to deeply understand Rails architecture and production-ready patterns. The blog features:

- **Public-facing blog**: Readers can browse published posts, read individual posts, and leave comments
- **Admin panel**: Authenticated authors can create, edit, publish/unpublish, and delete posts; manage categories; moderate comments
- **Posts with lifecycle**: Draft → Published states with published_at timestamps
- **Comments**: Readers can comment on published posts
- **Categories/Tags**: Posts can be organized by multiple categories (many-to-many)
- **Image uploads**: Posts support featured images via Active Storage
- **REST JSON API**: API endpoints for posts and comments (read operations at minimum)
- **Dockerized**: Entire development environment runs via Docker Compose

The primary purpose is **learning**, not shipping a product. Code should be educational with clear conventions.

## Constraints
- **Ruby**: Latest stable (3.3+)
- **Rails**: 8.x (latest stable)
- **Database**: PostgreSQL (via Docker)
- **Frontend**: Hotwire (Turbo + Stimulus), Tailwind CSS, Import Maps
- **Authentication**: Devise
- **Authorization**: Pundit (policy-based)
- **File uploads**: Active Storage (local storage for dev, configurable for production)
- **Testing**: RSpec (with FactoryBot, Shoulda Matchers)
- **CI/CD**: GitHub Actions
- **Linting**: RuboCop (with rubocop-rails, rubocop-rspec)
- **Containerization**: Docker + Docker Compose for full dev environment
- **API format**: Standard REST JSON endpoints

## Non-Goals
- GraphQL API
- Real-time features (Action Cable/WebSockets)
- Payment processing
- Multi-tenancy
- Production deployment (Heroku, AWS, etc.) — Docker for dev only
- Email delivery in production
- Full-text search (Elasticsearch/Meilisearch)
- Admin dashboard gem (ActiveAdmin, Administrate) — build custom admin for learning

## Acceptance Criteria
- [ ] `docker compose up` starts the full application (Rails + PostgreSQL)
- [ ] Public blog page lists published posts with pagination
- [ ] Individual post page shows post content, categories, and comments
- [ ] Users can sign up, sign in, and sign out via Devise
- [ ] Admin users can create, edit, publish/unpublish, and delete posts
- [ ] Admin users can manage categories (CRUD)
- [ ] Admin users can moderate (delete) comments
- [ ] Regular users can leave comments on published posts
- [ ] Posts support featured image uploads via Active Storage
- [ ] Posts can be assigned to multiple categories (many-to-many via join table)
- [ ] Posts have draft/published status with published_at timestamp
- [ ] Pundit policies enforce authorization (admin vs regular user)
- [ ] REST JSON API endpoints for listing/showing posts and comments
- [ ] RSpec test suite covers models, controllers, policies, and request specs
- [ ] RuboCop passes with zero offenses
- [ ] GitHub Actions CI runs tests and linting on push
- [ ] Code includes comments explaining Rails conventions and architectural decisions
- [ ] README documents project structure, key Rails concepts, and how each piece connects
- [ ] Database seeded with sample data for immediate exploration

## Assumptions Exposed & Resolved
| Assumption | Challenge | Resolution |
|------------|-----------|------------|
| "Simple" means minimal features | Challenged: would minimal features teach enough? | Full demo chosen: posts + comments + categories + auth + uploads + API |
| SQLite is fine for learning | Challenged: is SQLite realistic for production patterns? | PostgreSQL chosen — matches production reality, runs in Docker |
| Bootstrap or vanilla CSS | Challenged: what's the current Rails standard? | Tailwind CSS — modern Rails 8 default |
| Default Minitest is enough | Challenged: RSpec vs Minitest for industry relevance? | RSpec chosen — more widely used in Rails industry |
| Just need working code | Contrarian challenge: what if code alone isn't enough to learn? | Added: well-commented code + architecture README as deliverables |
| Admin panel via gem | Simplifier challenge: build vs buy for admin? | Build custom admin — better learning than a gem |
| "Everything" means max features | Challenged: is "everything" counterproductive? | Scoped to architecture understanding + production patterns |

## Technical Context
**Greenfield project** in `/Users/poom-work/codingZone/ruby-crud/`

### Recommended Project Structure (Rails 8 conventions)
```
app/
├── controllers/
│   ├── application_controller.rb
│   ├── posts_controller.rb          # Public blog
│   ├── comments_controller.rb       # Public comments
│   └── admin/
│       ├── base_controller.rb       # Admin namespace
│       ├── posts_controller.rb
│       ├── categories_controller.rb
│       └── comments_controller.rb
├── models/
│   ├── user.rb
│   ├── post.rb
│   ├── comment.rb
│   ├── category.rb
│   └── categorization.rb           # Join table model
├── policies/                        # Pundit policies
│   ├── application_policy.rb
│   ├── post_policy.rb
│   └── comment_policy.rb
├── views/
│   ├── posts/                       # Public views
│   ├── comments/
│   └── admin/                       # Admin views
│       ├── posts/
│       ├── categories/
│       └── comments/
└── controllers/api/
    └── v1/                          # API namespace
        ├── base_controller.rb
        ├── posts_controller.rb
        └── comments_controller.rb
```

### Key Gems
- `devise` — authentication
- `pundit` — authorization
- `image_processing` — Active Storage variants
- `kaminari` or `pagy` — pagination
- `rspec-rails` — testing framework
- `factory_bot_rails` — test factories
- `shoulda-matchers` — model/controller matchers
- `rubocop-rails` — Rails-specific linting
- `rubocop-rspec` — RSpec-specific linting

### Docker Setup
- `Dockerfile` — multi-stage Ruby/Rails image
- `docker-compose.yml` — Rails app + PostgreSQL services
- `.dockerignore` — exclude unnecessary files

## Ontology (Key Entities)

| Entity | Type | Fields | Relationships |
|--------|------|--------|---------------|
| User | core domain | email, password, name, role (admin/reader) | has_many Posts, has_many Comments |
| Post | core domain | title, body, status (draft/published), published_at, slug | belongs_to User, has_many Comments, has_many Categories (through Categorization), has_one_attached featured_image |
| Comment | core domain | body | belongs_to User, belongs_to Post |
| Category | core domain | name, slug, description | has_many Posts (through Categorization) |
| Categorization | supporting | (join table) | belongs_to Post, belongs_to Category |
| AdminPanel | supporting | (namespace, not a model) | Scoped controllers/views for admin CRUD |
| API | supporting | (namespace, not a model) | Versioned (v1) REST JSON endpoints |

## Ontology Convergence

| Round | Entity Count | New | Changed | Stable | Stability Ratio |
|-------|-------------|-----|---------|--------|----------------|
| 1 | 1 | 1 | - | - | N/A |
| 2 | 5 | 4 | 0 | 1 | 20% |
| 3 | 6 | 1 | 0 | 5 | 83% |
| 4 | 6 | 0 | 0 | 6 | 100% |
| 5 | 6 | 0 | 0 | 6 | 100% |
| 6 | 7 | 1 | 0 | 6 | 86% |
| 7 | 7 | 0 | 0 | 7 | 100% |
| 8 | 7 | 0 | 0 | 7 | 100% |

## Interview Transcript
<details>
<summary>Full Q&A (8 rounds)</summary>

### Round 0
**Q:** I see 3 top-level components: (1) Rails Foundation & Architecture, (2) CRUD Feature(s), (3) Popular Stack Integration. Is that topology right?
**A:** Looks right
**Ambiguity:** Not scored (topology confirmation)

### Round 1
**Q:** What application domain do you want to build to learn Rails architecture?
**A:** Blog
**Ambiguity:** 78% (Goal: 0.40, Constraints: 0.10, Criteria: 0.10)

### Round 2
**Q:** How feature-rich should the blog be?
**A:** Full demo (+ API) — Posts, comments, categories, auth, uploads, API layer
**Ambiguity:** 67% (Goal: 0.60, Constraints: 0.15, Criteria: 0.15)

### Round 3
**Q:** Which tech stack approach do you prefer?
**A:** Modern Rails with everything running via Docker
**Ambiguity:** 55% (Goal: 0.65, Constraints: 0.50, Criteria: 0.15)

### Round 4 (Contrarian Mode)
**Q:** What would make this project a success? What if "everything" is counterproductive?
**A:** Understand the architecture + Production-ready patterns
**Ambiguity:** 41% (Goal: 0.70, Constraints: 0.55, Criteria: 0.50)

### Round 5
**Q:** Which testing and quality tools should be included?
**A:** RSpec + GitHub Actions + RuboCop
**Ambiguity:** 34% (Goal: 0.75, Constraints: 0.72, Criteria: 0.50)

### Round 6 (Simplifier Mode)
**Q:** What blog structure — what's the simplest that teaches production patterns?
**A:** Public blog + admin panel with draft/published lifecycle
**Ambiguity:** 22% (Goal: 0.85, Constraints: 0.72, Criteria: 0.75)

### Round 7
**Q:** What concrete outcomes should this project deliver?
**A:** All of the above — working app + commented code + architecture README
**Ambiguity:** 22% (Goal: 0.85, Constraints: 0.72, Criteria: 0.80)

### Round 8
**Q:** Authorization gem and API format?
**A:** Pundit + REST JSON
**Ambiguity:** 15% (Goal: 0.90, Constraints: 0.85, Criteria: 0.80)

</details>
