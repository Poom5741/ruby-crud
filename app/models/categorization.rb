# Categorization — the join model between Post and Category
#
# WHY A MODEL INSTEAD OF HABTM?
# has_and_belongs_to_many (HABTM) uses a join table without a model.
# By creating an explicit Categorization model, we get:
# - Validations (post can't appear in the same category twice)
# - Easy querying: Categorization.where(post: post)
# - Future extensibility (add :position, :created_by, etc. without schema changes)
#
# BELONGS_TO DEFAULTS IN RAILS 5+:
# belongs_to associations are required by default in Rails 5+.
# This means creating a Categorization without a post_id or category_id
# will fail validation, even without explicit `validates :post_id, presence: true`.
class Categorization < ApplicationRecord
  belongs_to :post
  belongs_to :category

  # Belt-and-suspenders uniqueness validation at the model level.
  # The DB has a unique index on [post_id, category_id] — this adds a friendly
  # error message at the Rails level before the DB raises a uniqueness constraint.
  validates :post_id, uniqueness: { scope: :category_id }
end
