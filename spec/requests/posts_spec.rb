require 'rails_helper'

# Request specs test the full HTTP request/response cycle.
# They're preferred over controller specs in Rails 5+:
# - More realistic (actual HTTP request through the full middleware stack)
# - Tests routing + controller + view rendering together
# - Closer to how a real browser interacts with the app
#
# Devise::Test::IntegrationHelpers (added in rails_helper.rb) provides sign_in/sign_out.
RSpec.describe 'Posts', type: :request do
  # ============================================================
  # GET /posts (index)
  # ============================================================
  describe 'GET /posts' do
    context 'with published and draft posts' do
      # Use `let` instead of instance variables in `before` blocks.
      # `let` is lazy (evaluated on first use) and memoized per example.
      let(:published) { create(:post, :published) }
      let(:draft) { create(:post, :draft) }

      before do
        # Force creation so they exist before the GET request
        published
        draft
      end

      it 'returns HTTP 200' do
        get posts_path
        expect(response).to have_http_status(:ok)
      end

      it 'shows published posts' do
        get posts_path
        expect(response.body).to include(published.title)
      end

      it 'does not show draft posts' do
        get posts_path
        expect(response.body).not_to include(draft.title)
      end
    end

    context 'with no published posts' do
      it 'shows an empty state message' do
        get posts_path
        expect(response.body).to include('No posts yet')
      end
    end
  end

  # ============================================================
  # GET /posts/:slug (show)
  # ============================================================
  describe 'GET /posts/:slug' do
    context 'when the post is published' do
      let(:post) { create(:post, :published) }

      it 'returns HTTP 200' do
        get post_path(post.slug)
        expect(response).to have_http_status(:ok)
      end

      it 'shows the post title' do
        get post_path(post.slug)
        expect(response.body).to include(post.title)
      end

      it 'shows comments section' do
        get post_path(post.slug)
        expect(response.body).to include('Comments')
      end
    end

    context 'when the post is a draft' do
      let(:draft) { create(:post, :draft) }

      it 'returns HTTP 404' do
        # `find_by!` raises RecordNotFound for drafts.
        # Rails rescues it and returns a 404 response (show_exceptions: :rescuable in test env).
        get post_path(draft.slug)
        expect(response).to have_http_status(:not_found)
      end
    end

    context 'when the slug does not exist' do
      it 'returns HTTP 404' do
        get post_path('non-existent-slug')
        expect(response).to have_http_status(:not_found)
      end
    end
  end
end
