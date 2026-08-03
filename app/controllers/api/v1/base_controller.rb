# Api::V1::BaseController — shared base for all API v1 controllers
#
# API DESIGN PHILOSOPHY:
# This controller inherits from ApplicationController (not ActionController::API).
# This is a deliberate choice for a "hybrid" web+API app:
#
# Option A: Inherit from ApplicationController (chosen here)
# - Pros: Access to all middleware (sessions, cookies, authentication helpers)
# - Pros: Consistent behavior with web controllers
# - Cons: Slightly heavier than ActionController::API (loads browser middleware)
#
# Option B: Inherit from ActionController::API
# - Pros: Lighter, faster — strips out cookies, sessions, flash, etc.
# - Pros: Ideal for pure API services (microservices, mobile backends)
# - Cons: Loses access to session-based auth, Devise helpers
#
# For educational value, Option A shows how APIs coexist with web controllers.
#
# CSRF PROTECTION:
# Web browsers include a CSRF token (from cookies/meta tags) to prevent
# Cross-Site Request Forgery attacks. API clients (curl, mobile apps, etc.)
# don't send CSRF tokens — they use token-based auth (Bearer tokens, API keys).
# Skipping CSRF here is safe because API clients can't be tricked by CSRF attacks
# (they don't maintain sessions with cookies that can be hijacked).
#
# API VERSIONING:
# Versioning via URL namespaces (/api/v1/) is the most common approach:
# - Clients can pin to a version: GET /api/v1/posts
# - When the API changes, you create /api/v2/ without breaking v1 clients
# - Alternative: Accept-Version header (less discoverable)
# - Alternative: subdomain (api.example.com/v1/) — more complex DNS/routing
module Api
  module V1
    class BaseController < ApplicationController
      # Skip CSRF protection for API endpoints.
      # Web controllers rely on CSRF tokens in forms/cookies — APIs don't.
      # See: https://guides.rubyonrails.org/security.html#cross-site-request-forgery-csrf
      skip_before_action :verify_authenticity_token

      # Force JSON format for all API responses.
      #
      # WHY before_action vs routes `defaults: { format: :json }`?
      # The routes.rb already sets `defaults: { format: :json }` for the namespace.
      # This before_action is belt-and-suspenders — it ensures controllers render
      # JSON even if called in unexpected ways (e.g., during integration testing).
      #
      # Setting request.format modifies Rails content negotiation so that:
      # - `respond_to { |f| f.json }` blocks trigger correctly
      # - `render json:` returns Content-Type: application/json
      before_action :set_json_format

      # CENTRALIZED ERROR HANDLING:
      # rescue_from catches specific exceptions app-wide for this controller tree.
      # Without this, a missing record would raise an uncaught exception and return
      # a 500 HTML error page — useless for API clients expecting JSON.
      #
      # Convention: return 404 with a JSON body for missing records.
      # The error message comes from ActiveRecord: "Couldn't find Post with 'slug'=xyz"
      rescue_from ActiveRecord::RecordNotFound do |e|
        render json: { error: e.message }, status: :not_found
      end

      private

      # Force all responses to use JSON format.
      # API clients must receive JSON regardless of Accept header or URL extension.
      def set_json_format
        request.format = :json
      end
    end
  end
end
