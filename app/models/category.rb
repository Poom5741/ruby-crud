# Category model — organizes posts into topics
#
# WHY HAS_MANY :THROUGH INSTEAD OF HABTM?
# `has_and_belongs_to_many` (HABTM) creates an implicit join table with no model.
# `has_many :through` creates an explicit join model (Categorization).
# We use :through because:
# - Categorization model can add validations (unique pair, no duplicates)
# - Future flexibility: add ordering, added_by, etc. to the join
# - Easier to query and reason about (explicit > implicit)
class Category < ApplicationRecord
  # ============================================================
  # Associations
  # ============================================================
  has_many :categorizations, dependent: :destroy
  has_many :posts, through: :categorizations

  # ============================================================
  # Validations
  # ============================================================
  validates :name, presence: true, uniqueness: true
  validates :slug, presence: true, uniqueness: true

  # ============================================================
  # Callbacks
  # ============================================================
  # Generate slug from name before validation.
  # `on: :create` — only when creating, not updating (preserve existing URLs).
  before_validation :generate_slug, on: :create

  private

  # "Ruby on Rails" → "ruby-on-rails"
  def generate_slug
    self.slug = name&.parameterize
  end
end
