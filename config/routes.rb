Rails.application.routes.draw do
  # ============================================================
  # Devise Authentication Routes
  # ============================================================
  # devise_for generates all authentication routes:
  #   GET  /users/sign_up    → registrations#new
  #   POST /users            → registrations#create
  #   GET  /users/sign_in    → sessions#new
  #   POST /users/sign_in    → sessions#create
  #   DELETE /users/sign_out → sessions#destroy
  #   (and more for password recovery, etc.)
  devise_for :users

  # ============================================================
  # Health check — used by load balancers and uptime monitors
  # ============================================================
  get 'up' => 'rails/health#show', as: :rails_health_check

  # ============================================================
  # Public Blog Routes (Wave 5)
  # ============================================================
  # WHY root "posts#index"?
  # The root route defines what page loads at "/" (the homepage).
  # For a blog, the homepage should show the list of posts.
  root 'posts#index'

  # RESTful routes for posts:
  # `only: [:index, :show]` — public can only LIST and VIEW posts
  # `param: :slug` — use slug instead of id in URLs
  #   GET /posts         → posts#index  (list of published posts)
  #   GET /posts/:slug   → posts#show   (single post by slug)
  #
  # Nested resources for comments:
  # Comments are created WITHIN a post (URL: /posts/:post_slug/comments)
  # This makes the parent-child relationship explicit in the URL.
  resources :posts, only: %i[index show], param: :slug do
    resources :comments, only: [:create]
  end

  # ============================================================
  # Admin Namespace (Wave 6)
  # ============================================================
  # `namespace :admin` does two things:
  # 1. Adds /admin prefix to all URLs (e.g., /admin/posts)
  # 2. Looks for controllers in app/controllers/admin/
  # 3. Looks for views in app/views/admin/
  #
  # This isolates admin functionality from public routes cleanly.
  # Admin controllers inherit from Admin::BaseController which enforces auth.
  namespace :admin do
    # Admin dashboard redirects to posts list
    root 'posts#index'

    resources :posts do
      # member routes operate on a specific post (require :id in URL)
      # vs collection routes which operate on all posts (no :id needed)
      # PATCH /admin/posts/:id/publish   → admin/posts#publish
      # PATCH /admin/posts/:id/unpublish → admin/posts#unpublish
      member do
        patch :publish
        patch :unpublish
      end
    end

    resources :categories
    # Admin comments: only index (view all) and destroy (moderate)
    # Admins can't create comments via admin panel (public UI does that)
    resources :comments, only: %i[index destroy]
  end

  # ============================================================
  # REST JSON API Namespace (Wave 8)
  # ============================================================
  # `namespace :api` adds /api prefix and looks in app/controllers/api/
  # `namespace :v1` adds versioning: /api/v1/posts
  # Versioning matters because if the API changes, v1 keeps working while
  # new clients use v2. This is standard REST API design.
  #
  # `defaults: { format: :json }` makes all API routes return JSON by default.
  # Without this, clients must append .json or set Accept: application/json header.
  namespace :api, defaults: { format: :json } do
    namespace :v1 do
      resources :posts, only: %i[index show], param: :slug do
        resources :comments, only: [:index]
      end
    end
  end
end
