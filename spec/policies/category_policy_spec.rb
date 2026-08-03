require 'rails_helper'

# CategoryPolicy spec — verifies that only admins can manage categories.
RSpec.describe CategoryPolicy, type: :policy do
  let(:admin)    { create(:user, :admin) }
  let(:reader)   { create(:user, :reader) }
  let(:category) { create(:category) }

  def policy(user, record = category)
    described_class.new(user, record)
  end

  describe 'as admin' do
    it { expect(policy(admin).index?).to be true }
    it { expect(policy(admin).show?).to be true }
    it { expect(policy(admin).create?).to be true }
    it { expect(policy(admin).new?).to be true }
    it { expect(policy(admin).update?).to be true }
    it { expect(policy(admin).edit?).to be true }
    it { expect(policy(admin).destroy?).to be true }
  end

  describe 'as reader' do
    it { expect(policy(reader).index?).to be false }
    it { expect(policy(reader).show?).to be false }
    it { expect(policy(reader).create?).to be false }
    it { expect(policy(reader).new?).to be false }
    it { expect(policy(reader).update?).to be false }
    it { expect(policy(reader).edit?).to be false }
    it { expect(policy(reader).destroy?).to be false }
  end

  describe 'Scope' do
    let!(:first_category)  { create(:category) }
    let!(:second_category) { create(:category) }

    it 'admin scope returns all categories' do
      scope = CategoryPolicy::Scope.new(admin, Category.all).resolve
      expect(scope).to include(first_category, second_category)
    end
  end
end
