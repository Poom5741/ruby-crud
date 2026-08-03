require 'rails_helper'

# Admin Comments request specs — tests comment moderation actions.
RSpec.describe 'Admin::Comments', type: :request do
  let(:admin)   { create(:user, :admin) }
  let(:reader)  { create(:user, :reader) }
  let!(:comment) { create(:comment) }

  # ============================================================
  # GET /admin/comments (index)
  # ============================================================
  describe 'GET /admin/comments' do
    context 'as admin' do
      before { sign_in admin }

      it 'returns HTTP 200' do
        get admin_comments_path
        expect(response).to have_http_status(:ok)
      end

      it 'shows comments for moderation' do
        get admin_comments_path
        expect(response.body).to include(comment.body.first(50))
      end
    end

    context 'as reader' do
      before { sign_in reader }

      it 'redirects to root' do
        get admin_comments_path
        expect(response).to redirect_to(root_path)
      end
    end

    context 'as unauthenticated user' do
      it 'redirects to sign in' do
        get admin_comments_path
        expect(response).to redirect_to(new_user_session_path)
      end
    end
  end

  # ============================================================
  # DELETE /admin/comments/:id (destroy)
  # ============================================================
  describe 'DELETE /admin/comments/:id' do
    context 'as admin' do
      before { sign_in admin }

      it 'deletes the comment and redirects' do
        expect do
          delete admin_comment_path(comment)
        end.to change(Comment, :count).by(-1)
        expect(response).to redirect_to(admin_comments_path)
      end
    end

    context 'as reader' do
      before { sign_in reader }

      it 'redirects to root without deleting' do
        expect do
          delete admin_comment_path(comment)
        end.not_to change(Comment, :count)
        expect(response).to redirect_to(root_path)
      end
    end
  end
end
