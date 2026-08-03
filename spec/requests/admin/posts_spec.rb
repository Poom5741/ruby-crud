require 'rails_helper'

# Admin Posts request specs — test the full HTTP request/response cycle.
#
# REQUEST SPEC STRATEGY:
# 1. Admin user — all actions should succeed (2xx or redirect after save)
# 2. Reader user — all admin actions should redirect to root (require_admin! fires)
# 3. Unauthenticated user — should redirect to sign in (authenticate_user! fires)
#
# DEVISE SIGN IN:
# `sign_in user` (from Devise::Test::IntegrationHelpers) sets up the session
# so subsequent requests in the same example appear as coming from that user.
# This is configured in rails_helper.rb: `config.include Devise::Test::IntegrationHelpers, type: :request`
RSpec.describe 'Admin::Posts', type: :request do
  let(:admin)  { create(:user, :admin) }
  let(:reader) { create(:user, :reader) }
  let!(:post_record) { create(:post) }

  # ============================================================
  # GET /admin/posts (index)
  # ============================================================
  describe 'GET /admin/posts' do
    context 'as admin' do
      before { sign_in admin }

      it 'returns HTTP 200' do
        get admin_posts_path
        expect(response).to have_http_status(:ok)
      end

      it 'shows all posts including drafts' do
        draft = create(:post, :draft)
        get admin_posts_path
        expect(response.body).to include(post_record.title)
        expect(response.body).to include(draft.title)
      end
    end

    context 'as reader' do
      before { sign_in reader }

      it 'redirects to root' do
        get admin_posts_path
        expect(response).to redirect_to(root_path)
      end
    end

    context 'as unauthenticated user' do
      it 'redirects to sign in' do
        get admin_posts_path
        expect(response).to redirect_to(new_user_session_path)
      end
    end
  end

  # ============================================================
  # GET /admin/posts/new
  # ============================================================
  describe 'GET /admin/posts/new' do
    context 'as admin' do
      before { sign_in admin }

      it 'returns HTTP 200' do
        get new_admin_post_path
        expect(response).to have_http_status(:ok)
      end
    end

    context 'as reader' do
      before { sign_in reader }

      it 'redirects to root' do
        get new_admin_post_path
        expect(response).to redirect_to(root_path)
      end
    end
  end

  # ============================================================
  # POST /admin/posts (create)
  # ============================================================
  describe 'POST /admin/posts' do
    let(:valid_params) { { post: { title: 'New Post', body: 'Post body content', status: 'draft' } } }

    context 'as admin with valid params' do
      before { sign_in admin }

      it 'creates a post and redirects' do
        expect do
          post admin_posts_path, params: valid_params
        end.to change(Post, :count).by(1)
        expect(response).to redirect_to(admin_posts_path)
      end
    end

    context 'as admin with invalid params' do
      before { sign_in admin }

      it 'renders the form with errors' do
        post admin_posts_path, params: { post: { title: '', body: '' } }
        expect(response).to have_http_status(:unprocessable_entity)
      end
    end

    context 'as reader' do
      before { sign_in reader }

      it 'redirects to root without creating' do
        expect do
          post admin_posts_path, params: valid_params
        end.not_to change(Post, :count)
        expect(response).to redirect_to(root_path)
      end
    end
  end

  # ============================================================
  # GET /admin/posts/:id/edit
  # ============================================================
  describe 'GET /admin/posts/:id/edit' do
    context 'as admin' do
      before { sign_in admin }

      it 'returns HTTP 200' do
        get edit_admin_post_path(post_record)
        expect(response).to have_http_status(:ok)
      end
    end

    context 'as reader' do
      before { sign_in reader }

      it 'redirects to root' do
        get edit_admin_post_path(post_record)
        expect(response).to redirect_to(root_path)
      end
    end
  end

  # ============================================================
  # PATCH /admin/posts/:id (update)
  # ============================================================
  describe 'PATCH /admin/posts/:id' do
    context 'as admin with valid params' do
      before { sign_in admin }

      it 'updates the post and redirects' do
        patch admin_post_path(post_record), params: { post: { title: 'Updated Title', body: 'Updated body' } }
        expect(response).to redirect_to(admin_posts_path)
        expect(post_record.reload.title).to eq('Updated Title')
      end
    end

    context 'as reader' do
      before { sign_in reader }

      it 'redirects to root without updating' do
        original_title = post_record.title
        patch admin_post_path(post_record), params: { post: { title: 'Hacked Title', body: 'x' } }
        expect(response).to redirect_to(root_path)
        expect(post_record.reload.title).to eq(original_title)
      end
    end
  end

  # ============================================================
  # DELETE /admin/posts/:id (destroy)
  # ============================================================
  describe 'DELETE /admin/posts/:id' do
    context 'as admin' do
      before { sign_in admin }

      it 'deletes the post and redirects' do
        expect do
          delete admin_post_path(post_record)
        end.to change(Post, :count).by(-1)
        expect(response).to redirect_to(admin_posts_path)
      end
    end

    context 'as reader' do
      before { sign_in reader }

      it 'redirects to root without deleting' do
        expect do
          delete admin_post_path(post_record)
        end.not_to change(Post, :count)
        expect(response).to redirect_to(root_path)
      end
    end
  end

  # ============================================================
  # PATCH /admin/posts/:id/publish
  # ============================================================
  describe 'PATCH /admin/posts/:id/publish' do
    let(:draft_post) { create(:post, :draft) }

    context 'as admin' do
      before { sign_in admin }

      it 'publishes the post' do
        patch publish_admin_post_path(draft_post)
        expect(response).to redirect_to(admin_posts_path)
        expect(draft_post.reload.status).to eq('published')
        expect(draft_post.reload.published_at).not_to be_nil
      end
    end

    context 'as reader' do
      before { sign_in reader }

      it 'redirects to root without publishing' do
        patch publish_admin_post_path(draft_post)
        expect(response).to redirect_to(root_path)
        expect(draft_post.reload.status).to eq('draft')
      end
    end
  end

  # ============================================================
  # PATCH /admin/posts/:id/unpublish
  # ============================================================
  describe 'PATCH /admin/posts/:id/unpublish' do
    let(:published_post) { create(:post, :published) }

    context 'as admin' do
      before { sign_in admin }

      it 'unpublishes the post' do
        patch unpublish_admin_post_path(published_post)
        expect(response).to redirect_to(admin_posts_path)
        expect(published_post.reload.status).to eq('draft')
        expect(published_post.reload.published_at).to be_nil
      end
    end

    context 'as reader' do
      before { sign_in reader }

      it 'redirects to root without unpublishing' do
        patch unpublish_admin_post_path(published_post)
        expect(response).to redirect_to(root_path)
        expect(published_post.reload.status).to eq('published')
      end
    end
  end
end
