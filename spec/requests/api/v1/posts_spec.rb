require 'rails_helper'

# REQUEST SPEC vs CONTROLLER SPEC:
# Request specs (type: :request) test the full HTTP stack:
#   request → routing → middleware → controller → response
# They hit real routes and return real HTTP responses.
#
# Controller specs (type: :controller) test the controller in isolation,
# bypassing routing. Rails team recommends request specs for most cases
# because they test closer to real user behavior.
#
# API TESTING PATTERNS:
# 1. Parse response body: `JSON.parse(response.body)`
# 2. Assert status codes: `expect(response).to have_http_status(:ok)`
# 3. Assert content type: `expect(response.content_type).to include('application/json')`
# 4. Assert response structure: check presence of keys, array lengths
RSpec.describe 'Api::V1::Posts', type: :request do
  # ============================================================
  # GET /api/v1/posts — Index
  # ============================================================
  describe 'GET /api/v1/posts' do
    # Create test data BEFORE each example in this describe block.
    # let! (with bang) evaluates eagerly — creates records even if not referenced.
    # `let` (without bang) is lazy — only creates when first referenced.
    let!(:published_post) { create(:post, :published) }
    let!(:draft_post)     { create(:post, :draft) }

    before { get '/api/v1/posts' }

    # ============================================================
    # Response format
    # ============================================================
    it 'returns HTTP 200 OK' do
      expect(response).to have_http_status(:ok)
    end

    it 'returns JSON content type' do
      # Content-Type may include charset: "application/json; charset=utf-8"
      # Use `include` instead of `eq` to handle the charset portion.
      expect(response.content_type).to include('application/json')
    end

    # ============================================================
    # Published-only filter
    # ============================================================
    it 'returns only published posts' do
      # JSON.parse converts the response body string into a Ruby hash/array.
      # This is the standard way to inspect JSON API responses in specs.
      json = response.parsed_body
      posts = json['posts']

      expect(posts.length).to eq(1)
      expect(posts.first['slug']).to eq(published_post.slug)
    end

    it 'does not return draft posts' do
      json = response.parsed_body
      slugs = json['posts'].pluck('slug')
      expect(slugs).not_to include(draft_post.slug)
    end

    # ============================================================
    # Response structure
    # ============================================================
    it 'returns posts with expected fields' do
      json = response.parsed_body
      post_json = json['posts'].first

      # Verify whitelisted fields are present
      expect(post_json.keys).to include('title', 'slug', 'body', 'status', 'published_at')

      # Verify nested associations are included
      expect(post_json).to have_key('user')
      expect(post_json['user']).to have_key('name')
      expect(post_json).to have_key('categories')
    end

    it 'does not expose sensitive user fields' do
      json = response.parsed_body
      user_json = json['posts'].first['user']

      # Security check: ensure we're not leaking auth data
      expect(user_json.keys).not_to include('email', 'encrypted_password', 'role')
    end

    # ============================================================
    # Pagination metadata
    # ============================================================
    it 'includes pagination metadata' do
      json = response.parsed_body
      pagination = json['pagination']

      expect(pagination).to be_present
      # Only 1 published post exists, so total count is 1, on page 1
      expect(pagination['count']).to eq(1)
      expect(pagination['page']).to eq(1)
      expect(pagination['pages']).to eq(1)
    end
  end

  # ============================================================
  # GET /api/v1/posts/:slug — Show
  # ============================================================
  describe 'GET /api/v1/posts/:slug' do
    context 'when the post exists and is published' do
      let(:post) { create(:post, :published) }

      before { get "/api/v1/posts/#{post.slug}" }

      it 'returns HTTP 200 OK' do
        expect(response).to have_http_status(:ok)
      end

      it 'returns JSON content type' do
        expect(response.content_type).to include('application/json')
      end

      it 'returns the post with expected fields' do
        json = response.parsed_body

        expect(json['slug']).to eq(post.slug)
        expect(json['title']).to eq(post.title)
        expect(json).to have_key('user')
        expect(json).to have_key('categories')
        expect(json).to have_key('comments')
      end

      it 'includes comments in the response' do
        # Comments should be an array (may be empty for a new post)
        json = response.parsed_body
        expect(json['comments']).to be_an(Array)
      end

      context 'when the post has comments' do
        before do
          create(:comment, post: post)
          get "/api/v1/posts/#{post.slug}"
        end

        it 'includes comment data with user name' do
          json = response.parsed_body
          comment_json = json['comments'].first

          expect(comment_json).to have_key('body')
          expect(comment_json).to have_key('created_at')
          expect(comment_json['user']).to have_key('name')
        end

        it 'does not expose sensitive commenter fields' do
          json = response.parsed_body
          commenter = json['comments'].first['user']
          expect(commenter.keys).not_to include('email', 'encrypted_password')
        end
      end
    end

    context 'when the post is a draft' do
      # Draft posts should not be accessible via the public API.
      # They return 404 (same as non-existent) to avoid leaking content info.
      let(:draft_post) { create(:post, :draft) }

      before { get "/api/v1/posts/#{draft_post.slug}" }

      it 'returns HTTP 404 Not Found' do
        expect(response).to have_http_status(:not_found)
      end

      it 'returns a JSON error message' do
        json = response.parsed_body
        expect(json).to have_key('error')
      end
    end

    context 'when the slug does not exist' do
      # Non-existent slugs return 404 JSON (handled by BaseController rescue_from)
      before { get '/api/v1/posts/non-existent-slug' }

      it 'returns HTTP 404 Not Found' do
        expect(response).to have_http_status(:not_found)
      end

      it 'returns a JSON error body' do
        json = response.parsed_body
        expect(json).to have_key('error')
        expect(json['error']).to be_a(String)
      end
    end
  end
end
