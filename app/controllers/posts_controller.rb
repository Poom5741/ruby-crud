# PostsController handles the PUBLIC blog views.
# Only published posts are accessible here.
#
# MVC REQUEST LIFECYCLE (educational comment):
# 1. Browser sends GET /posts
# 2. Router matches to posts#index (config/routes.rb)
# 3. Rails instantiates PostsController
# 4. Runs before_action callbacks (none here)
# 5. Calls index action method
# 6. Action sets @pagy and @posts (instance variables accessible in views)
# 7. Rails renders app/views/posts/index.html.erb
# 8. Response sent back to browser
#
# N+1 QUERY PROBLEM AND SOLUTION:
# When displaying a list of posts with author names and categories:
# - WITHOUT .includes: 1 query for posts + 1 per post for user + 1 per post for categories
#   = 1 + N + N queries (N+1 problem). 10 posts = 21 queries. 100 posts = 201 queries.
# - WITH .includes: 3 queries total (posts, users, categories) regardless of post count.
# Active Record .includes loads associated records in a separate, efficient query.
class PostsController < ApplicationController
  # index: Show paginated list of published posts
  # ONLY published posts are shown to public — drafts are admin-only.
  def index
    # pagy() returns a Pagy object (pagination metadata) and the paginated collection.
    # @pagy is used in the view by `pagy_nav(@pagy)` to render page links.
    # Post.published.recent.includes() chains:
    #   published → WHERE status = 1
    #   recent    → ORDER BY published_at DESC
    #   includes  → eager-load user and categories to prevent N+1 queries
    @pagy, @posts = pagy(Post.published.recent.includes(:user, :categories))
  end

  # show: Display a single published post by its URL slug
  # Slug is used instead of ID for readable, SEO-friendly URLs:
  #   /posts/my-first-post  vs  /posts/42
  def show
    # find_by! raises ActiveRecord::RecordNotFound if not found (returns 404).
    # We also filter by published: drafts are not accessible via public URL.
    # This prevents enumeration of unpublished content.
    @post = Post.published.find_by!(slug: params.expect(:slug))

    # Eager-load comments with their users to prevent N+1 on the comments list.
    # `recent` scope orders by created_at DESC.
    @comments = @post.comments.recent.includes(:user)

    # Build an empty comment for the comment form.
    # @comment is used by the comment form partial to know the resource URL.
    @comment = Comment.new
  end
end
