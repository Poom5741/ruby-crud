require 'rails_helper'

RSpec.describe Categorization, type: :model do
  describe 'associations' do
    it { is_expected.to belong_to(:post) }
    it { is_expected.to belong_to(:category) }
  end

  describe 'validations' do
    # validate_uniqueness_of with Shoulda Matchers requires a persisted record.
    # With FK NOT NULL constraints, we need a fully valid subject.
    describe 'uniqueness of post_id scoped to category_id' do
      subject { create(:categorization) }

      it { is_expected.to validate_uniqueness_of(:post_id).scoped_to(:category_id) }
    end
  end

  it 'prevents duplicate post-category pairs' do
    post     = create(:post)
    category = create(:category)
    create(:categorization, post: post, category: category)
    duplicate = build(:categorization, post: post, category: category)
    expect(duplicate).not_to be_valid
  end
end
