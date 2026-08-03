require 'rails_helper'

# NESTED RESOURCE REQUEST SPECS:
# Comments are a nested resource under posts:
#   GET /api/v1/posts/:post_slug/comments
#
# We test:
# 1. Happy path — published post with comments
# 2. Edge case — published post without comments (empty array)
# 3. Error case — post not found (draft or non-existent slug)
#
# Testing nested resources means we must set up the parent (post)
# before exercising the child (comments) endpoint.
RSpec.describe 'Api::V1::Comments', type: :request do
  # ============================================================
  # GET /api/v1/posts/:post_slug/comments — Index
  # ============================================================
  describe 'GET /api/v1/posts/:post_slug/comments' do
    context 'when the post exists and is published' do
      let(:post) { create(:post, :published) }

      context 'with comments' do
        # Create 3 comments before each example.
        # Using before instead of let! because the variable is never referenced
        # directly in the test body — we only need the side effect (records in DB).
        before do
          create_list(:comment, 3, post: post)
          get "/api/v1/posts/#{post.slug}/comments"
        end

        it 'returns HTTP 200 OK' do
          expect(response).to have_http_status(:ok)
        end

        it 'returns JSON content type' do
          expect(response.content_type).to include('application/json')
        end

        it 'returns all comments for the post' do
          json = response.parsed_body
          # Response is an array of comment objects
          expect(json).to be_an(Array)
          expect(json.length).to eq(3)
        end

        it 'returns comments with expected fields' do
          json = response.parsed_body
          comment_json = json.first

          # Whitelisted fields should be present
          expect(comment_json).to have_key('body')
          expect(comment_json).to have_key('created_at')

          # Commenter name should be included
          expect(comment_json).to have_key('user')
          expect(comment_json['user']).to have_key('name')
        end

        it 'does not expose sensitive commenter data' do
          json = response.parsed_body
          commenter = json.first['user']

          # Security check: sensitive fields must not be returned
          expect(commenter.keys).not_to include('email', 'encrypted_password', 'role')
        end

        it 'returns comments ordered most-recent first' do
          # The Comment.recent scope orders by created_at DESC.
          # The most recently created comment should be first in the array.
          json = response.parsed_body
          timestamps = json.map { |c| Time.zone.parse(c['created_at']) }
          # Each timestamp should be >= the next one (descending order)
          expect(timestamps).to eq(timestamps.sort.reverse)
        end
      end

      context 'without comments' do
        before { get "/api/v1/posts/#{post.slug}/comments" }

        it 'returns an empty array' do
          json = response.parsed_body
          expect(json).to be_an(Array)
          expect(json).to be_empty
        end

        it 'returns HTTP 200 OK even with no comments' do
          expect(response).to have_http_status(:ok)
        end
      end
    end

    context 'when the post is a draft' do
      # Draft posts are not publicly accessible — their comments shouldn't be either.
      # The set_post before_action in CommentsController scopes to published posts.
      let(:draft_post) { create(:post, :draft) }

      before do
        create(:comment, post: draft_post)
        get "/api/v1/posts/#{draft_post.slug}/comments"
      end

      it 'returns HTTP 404 Not Found' do
        expect(response).to have_http_status(:not_found)
      end

      it 'returns a JSON error body' do
        json = response.parsed_body
        expect(json).to have_key('error')
      end
    end

    context 'when the post slug does not exist' do
      before { get '/api/v1/posts/totally-fake-post/comments' }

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
