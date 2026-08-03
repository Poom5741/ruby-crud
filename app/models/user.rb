# User model — the core authentication and authorization entity
#
# DEVISE MODULES EXPLAINED:
# Each module adds specific authentication functionality:
#   :database_authenticatable — stores a hashed password and validates credentials on sign in
#   :registerable           — allows users to sign up and delete their account
#   :recoverable            — enables "forgot password" email workflow
#   :rememberable           — implements "remember me" cookie
#   :validatable            — validates email format and password length (from config/initializers/devise.rb)
#
# WHY ENUM FOR ROLE?
# Rails enum maps integer DB values to human-readable names.
# - DB stores: 0 (reader), 1 (admin) — space-efficient
# - Rails provides: user.admin?, user.reader?, user.admin! (update role in-place)
# - Scopes: User.admin, User.reader — easy queries
# - Protected from arbitrary values (only defined roles accepted)
#
# WHY NOT A SEPARATE ROLES TABLE?
# For two fixed roles, an enum is simpler. If roles need to be dynamic (user-defined),
# a roles table + join table is better. For this blog, enum is the right choice.
class User < ApplicationRecord
  # Include default Devise modules
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  # Role enum: reader is the default (new users are readers until promoted).
  # The hash syntax { reader: 0, admin: 1 } maps names to DB integers.
  # Use the keyword syntax (`enum :role`) over the older class method style
  # (`enum role: ...`) for Rails 7+ compatibility.
  enum :role, { reader: 0, admin: 1 }

  # Validations — belt-and-suspenders alongside the DB-level null: false constraint
  validates :name, presence: true

  # ============================================================
  # Associations — defined here for completeness; added in Wave 4
  # ============================================================
  has_many :posts, dependent: :nullify       # Keep posts if user is deleted (soft ownership)
  has_many :comments, dependent: :destroy    # Delete comments if user is deleted
end
