# ApplicationController is the base class for ALL controllers.
# Every controller in this app inherits from it, so anything you include here
# (helpers, before_actions, rescue_from) applies everywhere.
#
# PAGY::METHOD:
# Pagy 43+ unified Backend/Frontend into a single Pagy::Method module.
# Including it here (controllers) provides the `pagy(collection)` method.
# Including it in ApplicationHelper (views) provides pagination link helpers.
# In older Pagy versions (<= 6), this was split into Pagy::Backend (controllers)
# and Pagy::Frontend (views). Pagy 43.x consolidates both into Pagy::Method.
class ApplicationController < ActionController::Base
  include Pagy::Method

  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  # Skipped in test environment because RSpec request specs send no User-Agent header,
  # which causes allow_browser to return 403 for all test requests.
  # Wrapping in `if` (not `unless modifier`) ensures the argument is only evaluated when non-test.
  allow_browser versions: :modern unless Rails.env.test?

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  # DEVISE STRONG PARAMETERS:
  # Devise uses its own set of permitted parameters (email, password, etc.).
  # Our User model has a `name` field that Devise doesn't know about by default.
  # `configure_permitted_parameters` adds `:name` to Devise's permitted params
  # so it's saved during sign_up and account_update.
  #
  # WHY before_action WITH if?
  # `devise_controller?` returns true only for Devise-managed controllers
  # (sessions, registrations, passwords). This avoids running param config
  # on every request — only when Devise is handling the request.
  before_action :configure_permitted_parameters, if: :devise_controller?

  private

  def configure_permitted_parameters
    # sign_up: permit :name when creating a new account
    devise_parameter_sanitizer.permit(:sign_up, keys: [:name])
    # account_update: permit :name when editing profile
    devise_parameter_sanitizer.permit(:account_update, keys: [:name])
  end
end
