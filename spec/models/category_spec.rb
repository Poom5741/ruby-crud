require 'rails_helper'

RSpec.describe Category, type: :model do
  describe 'associations' do
    it { is_expected.to have_many(:categorizations).dependent(:destroy) }
    it { is_expected.to have_many(:posts).through(:categorizations) }
  end

  describe 'validations' do
    it { is_expected.to validate_presence_of(:name) }
    it { is_expected.to validate_presence_of(:slug) }

    # Shoulda Matchers' validate_uniqueness_of needs a valid persisted record
    # to test against. Category has two unique fields (name, slug) that interact,
    # so we use a subject with all required fields populated.
    describe 'uniqueness of name' do
      subject { create(:category) }

      it { is_expected.to validate_uniqueness_of(:name) }
    end

    # Uniqueness test for slug — bypass before_validation callback by updating
    # a persisted record's slug directly (callback is on: :create only).
    it 'validates uniqueness of slug' do
      cat1 = create(:category)
      cat2 = create(:category)
      cat2.slug = cat1.slug
      expect(cat2).not_to be_valid
      expect(cat2.errors[:slug]).to include('has already been taken')
    end
  end

  describe '#generate_slug' do
    it 'generates a slug from the name on create' do
      category = create(:category, name: 'Ruby on Rails')
      expect(category.slug).to eq('ruby-on-rails')
    end

    it 'does not regenerate slug on update' do
      category = create(:category, name: 'Ruby on Rails')
      original_slug = category.slug
      # Update the name but slug should stay the same (on: :create callback)
      category.update!(name: 'Updated Name')
      expect(category.slug).to eq(original_slug)
    end
  end
end
