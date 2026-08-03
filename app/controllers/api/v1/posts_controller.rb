# Api::V1::PostsController — REST endpoint for blog posts
#
# ENDPOINTS:
#   GET /api/v1/posts          → index (paginated list of published posts)
#   GET /api/v1/posts/:slug    → show  (single post with comments)
#
# REST API DESIGN NOTES:
# - `only: [:index, :show]` in routes.rb means this is a READ-ONLY API.
#   Creating/updating posts requires authentication (use the admin panel).
# - `param: :slug` in routes replaces the default `:id` parameter with `:slug`.
#   Slugs are SEO-friendly ("hello-world" vs "42") and stable across DB migrations.
#
# RESPONSE SHAPING WITH as_json:
# Rails `as_json` lets you control which attributes to include in the JSON response.
# Options:
#   `only:`    — whitelist specific attributes (security best practice — don't leak internals)
#   `except:`  — blacklist attributes to exclude
#   `include:` — eager-load associations into the JSON response
#   `methods:` — include output of Ruby methods (computed attributes)
#
# WHY NOT JBUILDER OR JSONAPI-SERIALIZER?
# - `as_json`: Simple, zero dependencies, built into Rails. Best for small APIs.
# - `jbuilder` (.json.jbuilder views): More flexible, supports complex nesting.
#   Already in the Gemfile (Rails default). Good when views logic is complex.
# - `jsonapi-serializer` (or `fast_jsonapi`): Full JSON:API spec compliance.
#   Best for large APIs consumed by multiple clients (mobile apps, SPAs).
#
# For this educational blog, `as_json` demonstrates the concept clearly.
# A real production API would likely use a dedicated serializer.
module Api
  module V1
    class PostsController < Api::V1::BaseController
      # GET /api/v1/posts
      #
      # Returns a paginated list of published posts.
      # Query params: page=N (pagy handles this via Rack::Utils.parse_query)
      #
      # PAGINATION IN APIS:
      # Without pagination, a request for all posts could return thousands of records,
      # causing memory issues, slow responses, and poor client experience.
      # Pagy divides results into pages and provides metadata (total count, page info).
      #
      # RESPONSE STRUCTURE:
      # {
      #   "posts": [...],
      #   "pagination": {
      #     "count": 42,     # total records
      #     "page": 1,       # current page
      #     "items": 10,     # records per page
      #     "pages": 5       # total pages
      #   }
      # }
      def index
        # eager_load: avoids N+1 queries.
        # Without includes, each post in the loop fires a separate DB query for user/categories.
        # With includes, Rails fires ONE query with a JOIN (or separate batch query).
        # inspect with: `Post.includes(:user, :categories).to_sql`
        @pagy, @posts = pagy(
          Post.published.recent.includes(:user, :categories),
          items: 10
        )

        render json: {
          posts: @posts.as_json(
            # SECURITY: `only:` whitelists returned fields.
            # Never use `as_json` without `only:` — you might accidentally expose
            # internal fields (e.g., encrypted_password from Devise user records).
            only: %i[title slug body status published_at created_at],
            include: {
              # Include the author's name but NOT their email or role
              user: { only: [:name] },
              # Include category names and slugs for filtering/display
              categories: { only: %i[name slug] }
            }
          ),
          # Pagination metadata helps clients know how many pages exist.
          # Clients can use this to build "Load More" buttons or page indicators.
          pagination: pagy_metadata(@pagy)
        }
      end

      # GET /api/v1/posts/:slug
      #
      # Returns a single published post with its comments.
      #
      # ERROR HANDLING:
      # If the slug doesn't exist, ActiveRecord raises RecordNotFound.
      # Our BaseController's `rescue_from` catches this and returns 404 JSON.
      # This is "declarative error handling" — no if/rescue needed here.
      def show
        # Find by slug (not id) — matches the `param: :slug` route config.
        # `.published` scope ensures draft posts aren't accessible via the API.
        # Clients receive 404 for draft posts (same as non-existent) — prevents
        # leaking information about unpublished content.
        @post = Post.published.find_by!(slug: params.expect(:slug))

        render json: @post.as_json(
          only: %i[title slug body status published_at created_at],
          include: {
            user: { only: [:name] },
            categories: { only: %i[name slug] },
            # Include comments directly in the post response.
            # Alternative: require a separate GET /api/v1/posts/:slug/comments request.
            # Including comments here is convenient for "post detail" pages that need both.
            comments: {
              only: %i[body created_at],
              include: {
                # Include commenter name for display, but not their role/email
                user: { only: [:name] }
              }
            }
          }
        )
      end

      private

      # pagy_metadata extracts pagination info from a Pagy object.
      # Returns a hash suitable for JSON serialization:
      # { count:, page:, items:, pages:, ... }
      #
      # This is a helper from Pagy::Backend. We define it privately to make it
      # clear it's an internal implementation detail of this controller.
      def pagy_metadata(pagy)
        {
          count: pagy.count,
          page: pagy.page,
          items: pagy.limit,
          # pagy.last is the last page number, which equals total number of pages
          pages: pagy.last
        }
      end
    end
  end
end
