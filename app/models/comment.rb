# Comment model — user-generated content on published posts
#
# BELONGS_TO IN RAILS 5+:
# Both belongs_to associations are required by default.
# A comment MUST have a user (who wrote it) and a post (what it's on).
# This prevents orphaned comments (no author or no post).
#
# MODERATION:
# Comments can be deleted by admins (via Admin::CommentsController).
# If a user is deleted, their comments are also deleted (dependent: :destroy on User).
# If a post is deleted, all comments are deleted (dependent: :destroy on Post).
class Comment < ApplicationRecord
  belongs_to :user
  belongs_to :post

  # ============================================================
  # Validations
  # ============================================================
  validates :body, presence: true, length: { maximum: 1000 }

  # ============================================================
  # Scopes
  # ============================================================
  # Most recent comments first — used in post show page
  # WHY SCOPES OVER DEFAULT_SCOPE?
  # default_scope affects ALL queries (including admin views, eager loading).
  # Named scopes are explicit and only applied when you call them.
  scope :recent, -> { order(created_at: :desc) }
end
