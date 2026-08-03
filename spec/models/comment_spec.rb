require 'rails_helper'

RSpec.describe Comment, type: :model do
  describe 'associations' do
    it { is_expected.to belong_to(:user) }
    it { is_expected.to belong_to(:post) }
  end

  describe 'validations' do
    it { is_expected.to validate_presence_of(:body) }
    it { is_expected.to validate_length_of(:body).is_at_most(1000) }
  end

  describe '.recent' do
    it 'orders comments by creation time descending' do
      older_comment = create(:comment, created_at: 2.days.ago)
      newer_comment = create(:comment, created_at: 1.day.ago)
      expect(described_class.recent.first).to eq(newer_comment)
      expect(described_class.recent.last).to eq(older_comment)
    end
  end
end
