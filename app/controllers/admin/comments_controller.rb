# Admin::CommentsController — comment moderation for admins.
#
# MODERATION PATTERN:
# Admins don't create comments via the admin panel — that happens on the public blog.
# The admin panel only needs:
#   - index: View all comments (to find inappropriate ones)
#   - destroy: Delete inappropriate comments
#
# EAGER LOADING FOR MODERATION:
# `.includes(:user, :post)` prevents N+1 queries when displaying the comment list.
# For each comment, we want to show the author's name and the post title.
# Without includes: 1 query for comments + N queries for users + N queries for posts.
# With includes: 3 queries total regardless of comment count.
#
# This controller demonstrates that not all resources need full CRUD —
# `only: %i[index destroy]` in routes.rb limits this controller to just 2 actions.
module Admin
  class CommentsController < Admin::BaseController
    before_action :set_comment, only: [:destroy]

    # index: Show all comments across all posts for moderation.
    # Ordered by newest first so recent comments are easy to review.
    def index
      @pagy, @comments = pagy(
        policy_scope(Comment).includes(:user, :post).order(created_at: :desc)
      )
      authorize Comment
    end

    # destroy: Delete a comment (moderation action).
    # Admin might delete spam, offensive content, or test comments.
    def destroy
      authorize @comment
      @comment.destroy!
      redirect_to admin_comments_path, notice: 'Comment was successfully deleted.', status: :see_other
    end

    private

    def set_comment
      @comment = Comment.find(params.expect(:id))
    end
  end
end
