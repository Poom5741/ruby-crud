require 'rails_helper'

RSpec.describe Post, type: :model do
  # ============================================================
  # Associations
  # ============================================================
  describe 'associations' do
    it { is_expected.to belong_to(:user) }
    it { is_expected.to have_many(:comments).dependent(:destroy) }
    it { is_expected.to have_many(:categorizations).dependent(:destroy) }
    it { is_expected.to have_many(:categories).through(:categorizations) }
  end

  # ============================================================
  # Validations
  # ============================================================
  describe 'validations' do
    it { is_expected.to validate_presence_of(:title) }
    it { is_expected.to validate_presence_of(:body) }
    it { is_expected.to validate_presence_of(:slug) }
    it { is_expected.to validate_length_of(:title).is_at_most(255) }

    # Uniqueness test for slug — bypassing the before_validation callback
    # by using update (not create) to set the slug after creation.
    # We can't use build/create with a custom slug because generate_slug
    # overwrites it. Instead, we create two posts and then update one's slug.
    it 'validates uniqueness of slug' do
      post1 = create(:post)
      post2 = create(:post)
      # Directly update slug (bypasses before_validation :on => :create)
      post2.slug = post1.slug
      expect(post2).not_to be_valid
      expect(post2.errors[:slug]).to include('has already been taken')
    end
  end

  # ============================================================
  # Enum
  # ============================================================
  describe 'status enum' do
    it { is_expected.to define_enum_for(:status).with_values(draft: 0, published: 1) }

    it 'defaults to draft' do
      build(:post, status: nil)
      # The migration sets default: 0 so a new post starts as draft
      expect(described_class.new.status).to eq('draft')
    end
  end

  # ============================================================
  # Callbacks — slug generation
  # ============================================================
  describe '#generate_slug' do
    it 'generates a slug from the title on create' do
      post = create(:post, title: 'Hello World')
      expect(post.slug).to eq('hello-world')
    end

    it 'does not regenerate slug on update' do
      post = create(:post, title: 'Original Title')
      original_slug = post.slug
      post.update!(title: 'Updated Title')
      # on: :create means the callback only runs at creation
      expect(post.slug).to eq(original_slug)
    end
  end

  # ============================================================
  # Scopes
  # ============================================================
  describe 'scopes' do
    describe '.published' do
      it 'returns only published posts' do
        published_post = create(:post, :published)
        create(:post, :draft)
        expect(described_class.published).to include(published_post)
        expect(described_class.published.count).to eq(1)
      end
    end

    describe '.recent' do
      it 'orders by published_at descending' do
        older_post = create(:post, published_at: 2.days.ago)
        newer_post = create(:post, published_at: 1.day.ago)
        expect(described_class.recent.first).to eq(newer_post)
        expect(described_class.recent.last).to eq(older_post)
      end
    end
  end
end
