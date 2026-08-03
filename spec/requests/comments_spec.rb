require 'rails_helper'

RSpec.describe 'Comments', type: :request do
  let(:user) { create(:user) }
  let(:post_record) { create(:post, :published) }

  # ============================================================
  # POST /posts/:post_slug/comments (create)
  # ============================================================
  describe 'POST /posts/:post_slug/comments' do
    context 'when authenticated' do
      before { sign_in user }

      context 'with valid attributes' do
        let(:valid_params) { { comment: { body: 'A thoughtful comment' } } }

        it 'creates the comment' do
          expect do
            post post_comments_path(post_record.slug), params: valid_params
          end.to change(Comment, :count).by(1)
        end

        it 'returns Turbo Stream response for HTML requests' do
          post post_comments_path(post_record.slug),
               params: valid_params,
               headers: { 'Accept' => 'text/vnd.turbo-stream.html, text/html' }
          expect(response.media_type).to eq('text/vnd.turbo-stream.html')
        end

        it 'associates the comment with the current user' do
          post post_comments_path(post_record.slug), params: valid_params
          expect(Comment.last.user).to eq(user)
        end
      end

      context 'with invalid attributes (empty body)' do
        let(:invalid_params) { { comment: { body: '' } } }

        it 'does not create a comment' do
          expect do
            post post_comments_path(post_record.slug), params: invalid_params
          end.not_to change(Comment, :count)
        end

        it 'redirects back to the post' do
          post post_comments_path(post_record.slug), params: invalid_params
          expect(response).to redirect_to(post_path(post_record.slug))
        end
      end
    end

    context 'when not authenticated' do
      it 'redirects to sign in page' do
        post post_comments_path(post_record.slug),
             params: { comment: { body: 'A comment' } }
        expect(response).to redirect_to(new_user_session_path)
      end

      it 'does not create a comment' do
        expect do
          post post_comments_path(post_record.slug),
               params: { comment: { body: 'A comment' } }
        end.not_to change(Comment, :count)
      end
    end
  end
end
