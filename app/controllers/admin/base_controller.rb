# Admin::BaseController — the base class for ALL admin controllers.
#
# NAMESPACE ISOLATION:
# Admin controllers live in app/controllers/admin/ and inherit from this class.
# Public controllers (PostsController, CommentsController) inherit from ApplicationController.
# This separation ensures:
# 1. Admin authentication/authorization code is NOT accidentally applied to public routes
# 2. Admin controllers share common behavior (auth checks, layout) without repetition
# 3. API controllers can have their own base class with different behavior (no sessions, etc.)
#
# CONTROLLER INHERITANCE CHAIN:
#   Admin::PostsController
#     → Admin::BaseController     (authenticate + authorize)
#       → ApplicationController   (Pagy, browser check)
#         → ActionController::Base (all Rails controller magic)
#
# INCLUDE PUNDIT::AUTHORIZATION HERE ONLY:
# We include Pundit::Authorization in Admin::BaseController, NOT in ApplicationController.
# This is intentional — public routes don't use Pundit (they have simpler access rules),
# and API routes have their own authorization strategy.
# Including Pundit everywhere would require all controllers to call `authorize` or
# `skip_authorization`, which adds noise and risk of forgotten authorization checks.
#
# BEFORE_ACTION CHAIN:
# The before_actions run in order for every admin request:
# 1. `authenticate_user!` (from Devise) — redirects to sign-in if not logged in
# 2. `require_admin!` — redirects to root if logged in but not admin
# This two-step chain is explicit and easy to reason about.
module Admin
  class BaseController < ApplicationController
    # Pundit::Authorization provides:
    #   `authorize @record`          — checks policy, raises NotAuthorizedError if denied
    #   `policy_scope(Model)`        — returns filtered collection based on policy Scope
    #   `policy(@record)`            — returns the policy object (useful in views)
    #   `verify_authorized`          — can be called in after_action to ensure authorize was called
    include Pundit::Authorization

    # 1. Ensure user is authenticated (Devise helper)
    # Devise redirects unauthenticated users to sign_in_path with an alert.
    before_action :authenticate_user!

    # 2. Ensure authenticated user has admin role
    before_action :require_admin!

    # Use a separate admin layout (app/views/layouts/admin.html.erb).
    # The admin layout has a sidebar with navigation, distinct from the public blog layout.
    # Controllers can override this with `layout false` or a different layout name.
    layout 'admin'

    # Rescue from Pundit's NotAuthorizedError gracefully.
    # Without this, a failed `authorize` call would raise an unhandled exception (500 error).
    # With rescue_from, we redirect with a helpful message instead.
    #
    # WHY rescue_from OVER rescue IN EACH ACTION?
    # DRY principle — defining it once here handles all authorization failures in all
    # admin controllers. Individual controllers don't need to think about it.
    rescue_from Pundit::NotAuthorizedError, with: :handle_unauthorized

    private

    # require_admin! checks if the current user has the admin role.
    # This is the "coarse-grained" check: are you allowed in the admin area at all?
    # Pundit policies provide "fine-grained" checks: can you perform THIS action?
    # Both layers work together:
    #   - require_admin! keeps readers out of the admin area entirely
    #   - Pundit policies control what admins can do within the area
    def require_admin!
      redirect_to root_path, alert: 'You are not authorized to access the admin area.' unless current_user&.admin?
    end

    # handle_unauthorized is called when Pundit::NotAuthorizedError is raised.
    # This happens when `authorize @record` fails (policy method returns false).
    # We redirect to the admin dashboard with an alert instead of showing a 403 error.
    def handle_unauthorized
      redirect_to admin_root_path, alert: 'You are not authorized to perform this action.'
    end
  end
end
