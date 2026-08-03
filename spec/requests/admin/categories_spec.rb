require 'rails_helper'

# Admin Categories request specs.
RSpec.describe 'Admin::Categories', type: :request do
  let(:admin)    { create(:user, :admin) }
  let(:reader)   { create(:user, :reader) }
  let!(:category) { create(:category) }

  # ============================================================
  # GET /admin/categories (index)
  # ============================================================
  describe 'GET /admin/categories' do
    context 'as admin' do
      before { sign_in admin }

      it 'returns HTTP 200' do
        get admin_categories_path
        expect(response).to have_http_status(:ok)
      end

      it 'shows all categories' do
        get admin_categories_path
        expect(response.body).to include(category.name)
      end
    end

    context 'as reader' do
      before { sign_in reader }

      it 'redirects to root' do
        get admin_categories_path
        expect(response).to redirect_to(root_path)
      end
    end

    context 'as unauthenticated user' do
      it 'redirects to sign in' do
        get admin_categories_path
        expect(response).to redirect_to(new_user_session_path)
      end
    end
  end

  # ============================================================
  # POST /admin/categories (create)
  # ============================================================
  describe 'POST /admin/categories' do
    let(:valid_params) { { category: { name: 'Ruby on Rails', description: 'Rails framework topics' } } }

    context 'as admin with valid params' do
      before { sign_in admin }

      it 'creates a category and redirects' do
        expect do
          post admin_categories_path, params: valid_params
        end.to change(Category, :count).by(1)
        expect(response).to redirect_to(admin_categories_path)
      end
    end

    context 'as admin with invalid params' do
      before { sign_in admin }

      it 'renders the form with errors' do
        post admin_categories_path, params: { category: { name: '' } }
        expect(response).to have_http_status(:unprocessable_entity)
      end
    end

    context 'as reader' do
      before { sign_in reader }

      it 'redirects to root without creating' do
        expect do
          post admin_categories_path, params: valid_params
        end.not_to change(Category, :count)
        expect(response).to redirect_to(root_path)
      end
    end
  end

  # ============================================================
  # PATCH /admin/categories/:id (update)
  # ============================================================
  describe 'PATCH /admin/categories/:id' do
    context 'as admin' do
      before { sign_in admin }

      it 'updates and redirects' do
        patch admin_category_path(category), params: { category: { name: 'Updated Category', description: 'desc' } }
        expect(response).to redirect_to(admin_categories_path)
        expect(category.reload.name).to eq('Updated Category')
      end
    end

    context 'as reader' do
      before { sign_in reader }

      it 'redirects to root without updating' do
        original_name = category.name
        patch admin_category_path(category), params: { category: { name: 'Hacked', description: 'x' } }
        expect(response).to redirect_to(root_path)
        expect(category.reload.name).to eq(original_name)
      end
    end
  end

  # ============================================================
  # DELETE /admin/categories/:id (destroy)
  # ============================================================
  describe 'DELETE /admin/categories/:id' do
    context 'as admin' do
      before { sign_in admin }

      it 'deletes and redirects' do
        expect do
          delete admin_category_path(category)
        end.to change(Category, :count).by(-1)
        expect(response).to redirect_to(admin_categories_path)
      end
    end

    context 'as reader' do
      before { sign_in reader }

      it 'redirects to root without deleting' do
        expect do
          delete admin_category_path(category)
        end.not_to change(Category, :count)
        expect(response).to redirect_to(root_path)
      end
    end
  end
end
