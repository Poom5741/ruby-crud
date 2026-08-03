# PostPolicy — controls who can do what with Post records.
#
# PUNDIT POLICY NAMING CONVENTION:
# Pundit automatically finds the policy for a model by appending "Policy" to the model name.
# `authorize @post` in a controller → Pundit looks for PostPolicy
# `authorize Post` (class-level) → also uses PostPolicy
#
# HOW PUNDIT RESOLVES POLICIES:
# When you call `authorize @post` in a controller that includes Pundit::Authorization,
# Pundit calls `PostPolicy.new(current_user, @post)` and then calls the method
# matching the current action (e.g., `index?`, `create?`, `update?`).
# If the method returns false, Pundit raises Pundit::NotAuthorizedError.
#
# POLICY-BASED vs ROLE-BASED AUTHORIZATION:
# - Role-based: "Admin users can do everything" (simple but coarse-grained)
# - Policy-based: "This specific user can do this specific action on this specific record"
# Pundit is policy-based but we use the admin? role check as the authorization criteria.
# This gives us the flexibility to make rules more granular later (e.g., authors can edit
# their own posts) without changing the controller code.
#
# SCOPE CLASS:
# Pundit Scope is used with `policy_scope(Post)` in controllers.
# It returns a filtered ActiveRecord relation — admins see all posts,
# readers see only published posts.
class PostPolicy < ApplicationPolicy
  # index?: Can the user see the list of all posts?
  # Admins can see all (including drafts); readers can see published via public routes.
  # In the admin namespace, only admins ever reach this point (BaseController guards).
  def index?
    true
  end

  # show?: Can the user view a single post?
  def show?
    true
  end

  # create?/new?: Can the user create a new post?
  # Only admins can write posts (this is an admin-managed blog).
  def create?
    user.admin?
  end

  def new?
    create?
  end

  # update?/edit?: Can the user edit an existing post?
  def update?
    user.admin?
  end

  def edit?
    update?
  end

  # destroy?: Can the user delete a post?
  def destroy?
    user.admin?
  end

  # publish?/unpublish?: Custom actions — only admins can change publication status.
  # These correspond to the custom member routes in config/routes.rb:
  #   PATCH /admin/posts/:id/publish
  #   PATCH /admin/posts/:id/unpublish
  def publish?
    user.admin?
  end

  def unpublish?
    user.admin?
  end

  # Scope: determines WHICH posts a user can see in list views.
  # Used via `policy_scope(Post)` in the admin posts controller index action.
  #
  # WHY A SCOPE CLASS?
  # `authorize` checks access to a single record.
  # `policy_scope` filters a collection — answering "which records should this user see?"
  # Without scoping, admin#index could accidentally show draft posts to readers.
  class Scope < ApplicationPolicy::Scope
    def resolve
      if user.admin?
        # Admin sees ALL posts regardless of status (drafts, published)
        scope.all
      else
        # Readers only see published posts
        scope.published
      end
    end
  end
end
