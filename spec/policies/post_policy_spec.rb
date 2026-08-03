require 'rails_helper'

# Policy specs test Pundit policy objects in isolation.
#
# WHY TEST POLICIES SEPARATELY?
# Policy objects are plain Ruby classes — no HTTP, no database reads in the policy itself.
# Testing them in isolation is fast and focused.
# We verify that each policy method returns the correct boolean for admin vs reader.
#
# PATTERN: We instantiate the policy directly and call policy methods.
# `PostPolicy.new(user, post).create?` — mirrors what Pundit does internally.
# This is more explicit than using the `have_permissions` custom matcher from pundit-matchers gem.
RSpec.describe PostPolicy, type: :policy do
  # Use let for test data — lazy-evaluated, only created when referenced.
  # Factories defined in spec/factories/users.rb and spec/factories/posts.rb.
  let(:admin) { create(:user, :admin) }
  let(:reader) { create(:user, :reader) }
  let(:post) { create(:post) }

  # Helper to instantiate the policy cleanly.
  # Returns a PostPolicy for the given user and record.
  def policy(user, record = post)
    described_class.new(user, record)
  end

  # ============================================================
  # Admin permissions — admin can do everything
  # ============================================================
  describe 'as admin' do
    it { expect(policy(admin).index?).to be true }
    it { expect(policy(admin).show?).to be true }
    it { expect(policy(admin).create?).to be true }
    it { expect(policy(admin).new?).to be true }
    it { expect(policy(admin).update?).to be true }
    it { expect(policy(admin).edit?).to be true }
    it { expect(policy(admin).destroy?).to be true }
    it { expect(policy(admin).publish?).to be true }
    it { expect(policy(admin).unpublish?).to be true }
  end

  # ============================================================
  # Reader permissions — readers can only view
  # ============================================================
  describe 'as reader' do
    it { expect(policy(reader).index?).to be true }
    it { expect(policy(reader).show?).to be true }
    it { expect(policy(reader).create?).to be false }
    it { expect(policy(reader).new?).to be false }
    it { expect(policy(reader).update?).to be false }
    it { expect(policy(reader).edit?).to be false }
    it { expect(policy(reader).destroy?).to be false }
    it { expect(policy(reader).publish?).to be false }
    it { expect(policy(reader).unpublish?).to be false }
  end

  # ============================================================
  # Scope — determines which posts each user can see in a list
  # ============================================================
  describe 'Scope' do
    # Scope is tested by calling .resolve on the Scope object directly.
    # We check that the scope returns the right records for each user type.
    let!(:published_post) { create(:post, :published) }
    let!(:draft_post)     { create(:post, :draft) }

    it 'admin scope returns all posts' do
      scope = PostPolicy::Scope.new(admin, Post.all).resolve
      expect(scope).to include(published_post, draft_post)
    end

    it 'reader scope returns only published posts' do
      scope = PostPolicy::Scope.new(reader, Post.all).resolve
      expect(scope).to include(published_post)
      expect(scope).not_to include(draft_post)
    end
  end
end
