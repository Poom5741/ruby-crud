require 'rails_helper'

# User model spec
#
# HOW TO READ THIS SPEC:
# `describe` groups related tests; `context` describes a specific scenario.
# `it { should ... }` is a Shoulda Matcher one-liner (no setup, pure declaration testing).
# `it "..." do ... end` is a full example with custom setup.
#
# RSpec NAMING CONVENTION:
# - `describe` on the class: tests the public API
# - `describe "#method_name"` (lowercase): instance method
# - `describe ".method_name"` (uppercase): class method
RSpec.describe User, type: :model do
  # ============================================================
  # Validations — tested with Shoulda Matchers one-liners
  # ============================================================
  # Shoulda Matchers actually creates a user, sets the attribute to nil/blank,
  # and verifies that Active Record's `valid?` returns false.
  # Much more thorough than just checking validates :name, presence: true exists!
  describe 'validations' do
    it { is_expected.to validate_presence_of(:name) }
    it { is_expected.to validate_presence_of(:email) }

    # validate_uniqueness_of needs a valid record in DB.
    # The User model has a NOT NULL constraint on `name` — Devise creates records
    # without a name by default, causing the uniqueness check to fail.
    # We use a subject with all required fields filled in.
    describe 'uniqueness of email' do
      subject { create(:user) }

      it { is_expected.to validate_uniqueness_of(:email).case_insensitive }
    end
  end

  # ============================================================
  # Associations
  # ============================================================
  describe 'associations' do
    it { is_expected.to have_many(:posts) }
    it { is_expected.to have_many(:comments).dependent(:destroy) }
  end

  # ============================================================
  # Enum — role attribute
  # ============================================================
  describe 'role enum' do
    # define_enum_for verifies that the enum is defined with the right values
    it { is_expected.to define_enum_for(:role).with_values(reader: 0, admin: 1) }

    it 'defaults to reader' do
      user = build(:user)
      expect(user.role).to eq('reader')
    end

    it 'can be set to admin' do
      user = build(:user, :admin)
      expect(user).to be_admin
    end
  end

  # ============================================================
  # Devise modules — verify expected behavior
  # ============================================================
  describe 'Devise authentication' do
    it 'is valid with all required attributes' do
      user = build(:user)
      expect(user).to be_valid
    end

    it 'requires a password' do
      user = build(:user, password: nil, password_confirmation: nil)
      expect(user).not_to be_valid
    end

    it 'requires password and confirmation to match' do
      user = build(:user, password: 'password123', password_confirmation: 'different')
      expect(user).not_to be_valid
    end
  end
end
