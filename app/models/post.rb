# Post model — the central entity in this blog application
#
# ACTIVE RECORD ASSOCIATIONS:
# belongs_to :user          — each post has one author (foreign key: user_id)
# has_many :comments        — one post has many comments
# has_many :categorizations — join table records
# has_many :categories      — through join table (many-to-many relationship)
# has_one_attached          — Active Storage attachment (one file per post)
#
# HAS_MANY :THROUGH vs HABTM:
# `has_many :categories, through: :categorizations` uses an explicit join model.
# Alternative: `has_and_belongs_to_many :categories` (HABTM) — no join model.
# We prefer has_many :through because:
# 1. The join model (Categorization) can have extra attributes in the future
# 2. You can validate the join (e.g., prevent duplicate categorizations)
# 3. It's more explicit and follows Rails best practices
#
# ENUM:
# status is stored as an integer in the DB (0=draft, 1=published).
# Rails enum provides: post.draft?, post.published?, post.draft!, post.published!
# Also creates scopes: Post.draft, Post.published (but we define our own below)
#
# ACTIVE STORAGE (has_one_attached):
# Active Storage tables are created by 'rails new' (part of Rails defaults since 5.2).
# The `has_one_attached :featured_image` declaration adds:
# - @post.featured_image.attached? → true/false
# - @post.featured_image.attach(io: ...) → upload a file
# - @post.featured_image.variant(resize_to_limit: [800, 600]) → create a variant
# Rails stores the file locally (config/storage.yml) in development, S3 in production.
class Post < ApplicationRecord
  # ============================================================
  # Associations
  # ============================================================
  belongs_to :user

  # dependent: :destroy means: when a post is deleted, delete all its comments.
  # Alternative: dependent: :nullify (set foreign key to null instead of deleting).
  # For comments, deleting with the post makes sense (orphaned comments are useless).
  has_many :comments, dependent: :destroy
  has_many :categorizations, dependent: :destroy
  has_many :categories, through: :categorizations

  # Active Storage attachment — stores file metadata in active_storage_blobs
  # and active_storage_attachments tables. Actual files stored in config/storage.yml service.
  has_one_attached :featured_image

  # ============================================================
  # Enum
  # ============================================================
  enum :status, { draft: 0, published: 1 }

  # ============================================================
  # Validations
  # ============================================================
  validates :title, presence: true, length: { maximum: 255 }
  validates :body, presence: true
  validates :slug, presence: true, uniqueness: true

  # Active Storage custom validation — validates uploaded image
  # content_type: prevent uploading of non-image files (security)
  # size: prevent huge uploads that would slow down page loads
  # WHY CUSTOM VALIDATOR? Rails 8 built-in Active Storage doesn't include
  # content_type/size validators by default. We use a custom method for clarity.
  validate :featured_image_acceptable, if: :featured_image_attached?

  # ============================================================
  # Callbacks
  # ============================================================
  # before_validation runs BEFORE Rails checks validations.
  # This ensures slug is set from title before uniqueness is checked.
  # `on: :create` means this only runs when creating new records, not on updates.
  # (We don't want to regenerate slugs on update — that would break existing URLs)
  before_validation :generate_slug, on: :create

  # ============================================================
  # Scopes
  # ============================================================
  # Scopes are reusable query fragments that can be chained:
  # `Post.published.recent` generates:
  #   WHERE status = 1 ORDER BY published_at DESC
  #
  # WHY SCOPES OVER CLASS METHODS?
  # Scopes always return a relation (chainable). Class methods returning nil break chaining.
  scope :published, -> { where(status: :published) }
  scope :recent,    -> { order(published_at: :desc) }

  private

  # generate_slug converts the post title to a URL-safe string.
  # "Hello World! This is a Post" → "hello-world-this-is-a-post"
  # `parameterize` is a Rails String method that:
  # 1. Downcases the string
  # 2. Replaces spaces with hyphens
  # 3. Removes special characters
  # `&.` (safe navigation operator) prevents nil error if title is nil
  def generate_slug
    self.slug = title&.parameterize
  end

  def featured_image_attached?
    featured_image.attached?
  end

  # Custom Active Storage validation:
  # Validates content type (image only) and file size (<= 5MB).
  # Called automatically by validate :featured_image_acceptable.
  def featured_image_acceptable
    allowed_types = %w[image/png image/jpeg image/webp]

    unless featured_image.content_type.in?(allowed_types)
      errors.add(:featured_image, 'must be a PNG, JPEG, or WebP image')
    end

    return unless featured_image.byte_size > 5.megabytes

    errors.add(:featured_image, 'is too large (maximum is 5MB)')
  end
end
