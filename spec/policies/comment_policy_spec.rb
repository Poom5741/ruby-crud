require 'rails_helper'

# CommentPolicy spec — tests asymmetric permissions:
# create is open to any authenticated user, destroy is admin-only.
RSpec.describe CommentPolicy, type: :policy do
  let(:admin)   { create(:user, :admin) }
  let(:reader)  { create(:user, :reader) }
  let(:comment) { create(:comment) }

  def policy(user, record = comment)
    described_class.new(user, record)
  end

  describe 'as admin' do
    it { expect(policy(admin).index?).to be true }
    it { expect(policy(admin).create?).to be true }
    it { expect(policy(admin).destroy?).to be true }
  end

  describe 'as reader' do
    # Readers can create comments (public blog feature)
    it { expect(policy(reader).index?).to be false }
    it { expect(policy(reader).create?).to be true }
    # Readers cannot delete comments (moderation is admin-only)
    it { expect(policy(reader).destroy?).to be false }
  end

  describe 'as unauthenticated user (nil)' do
    # Unauthenticated users cannot create or destroy comments.
    # user.present? is false when user is nil.
    it { expect(policy(nil).create?).to be false }
    it { expect(policy(nil).destroy?).to be false }
  end

  describe 'Scope' do
    let!(:first_comment)  { create(:comment) }
    let!(:second_comment) { create(:comment) }

    it 'admin scope returns all comments' do
      scope = CommentPolicy::Scope.new(admin, Comment.all).resolve
      expect(scope).to include(first_comment, second_comment)
    end
  end
end
