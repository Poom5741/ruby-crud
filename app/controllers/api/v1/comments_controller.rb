# Api::V1::CommentsController — REST endpoint for comments on a post
#
# NESTED RESOURCE DESIGN:
# This controller is nested under posts:
#   GET /api/v1/posts/:post_slug/comments
#
# WHY NEST COMMENTS UNDER POSTS?
# Comments belong to a post — they don't exist independently.
# Nesting the URL makes the parent-child relationship explicit:
#   /api/v1/posts/hello-world/comments  ← "comments for the 'hello-world' post"
#
# Alternative (flat) design:
#   /api/v1/comments?post_slug=hello-world  ← less RESTful, relationship implicit
#
# NESTED ROUTES IN RAILS:
# `resources :posts, param: :slug do; resources :comments; end` generates:
#   GET /api/v1/posts/:post_slug/comments → api/v1/comments#index
# The post slug is available as `params[:post_slug]` (Rails auto-names it).
#
# WHY ONLY :index?
# Comments are READ-ONLY in this API (same as posts).
# Creating comments requires auth (web UI handles this via POST /posts/:slug/comments).
# This keeps the public API simple and focused on consumption, not creation.
module Api
  module V1
    class CommentsController < Api::V1::BaseController
      # Load the parent post before any action.
      # This validates the post exists AND that it's published (draft posts have no public comments).
      # If the post slug is invalid, BaseController's rescue_from returns 404 JSON.
      before_action :set_post

      # GET /api/v1/posts/:post_slug/comments
      #
      # Returns comments for a specific post, ordered most-recent first.
      #
      # WHY NOT PAGINATE COMMENTS?
      # For simplicity in this educational project, we return all comments.
      # A production API would paginate here too (a post with 10,000 comments
      # would be slow and memory-intensive without pagination).
      def index
        # Load comments through the post association.
        # `@post.comments` scopes to this post automatically (no WHERE clause needed).
        # `.recent` applies the scope defined on Comment: ORDER BY created_at DESC
        # `.includes(:user)` prevents N+1 when rendering user.name for each comment
        @comments = @post.comments.recent.includes(:user)

        render json: @comments.as_json(
          # Whitelist fields — never expose all model attributes
          only: %i[body created_at],
          include: {
            # Include commenter name so clients can display "Posted by Jane"
            user: { only: [:name] }
          }
        )
      end

      private

      # Load and validate the parent post.
      # Using `find_by!` (with bang) raises ActiveRecord::RecordNotFound if not found.
      # BaseController's `rescue_from ActiveRecord::RecordNotFound` handles this gracefully.
      #
      # WHY `params[:post_slug]` not `params[:id]`?
      # Nested resource routes name the parent param as `:parent_resource_param_singular`.
      # Since posts use `param: :slug`, the nested param is `:post_slug`.
      # You can verify this with: `rails routes | grep api`
      def set_post
        @post = Post.published.find_by!(slug: params.expect(:post_slug))
      end
    end
  end
end
