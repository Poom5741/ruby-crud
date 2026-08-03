# User factory — generates test users using FactoryBot + Faker
#
# WHY FACTORIES OVER FIXTURES?
# Rails fixtures are static YAML files — every test shares the same data.
# FactoryBot factories are Ruby code — each test creates fresh, unique objects.
# - Factories are explicit: you see exactly what data your test creates
# - Traits allow variations without duplication
# - Sequences prevent uniqueness constraint failures (unique emails)
# - `build_stubbed` creates objects without hitting the database (blazing fast)
#
# FAKER USAGE:
# Faker generates realistic-looking fake data. This matters because:
# - Tests catch format-specific bugs (real email formats, real-looking names)
# - Each test run gets DIFFERENT data (reduces risk of tests passing only for hardcoded values)
FactoryBot.define do
  factory :user do
    # Faker::Internet.unique.email generates a unique email each time.
    # The `unique` ensures no two factories in the same test run get the same email,
    # which would violate the unique index on users.email.
    email { Faker::Internet.unique.email }
    name  { Faker::Name.name }
    password { 'password123' }
    password_confirmation { 'password123' }
    # Default role is reader (enum value 0), matching the DB default.
    # New users are readers; admins must be explicitly promoted.
    role { :reader }

    # ============================================================
    # Traits — variations on the base factory
    # ============================================================
    # Traits are mixed in when creating: create(:user, :admin)
    # This is more readable than: create(:user, role: :admin)
    # and allows grouping related attributes together.
    trait :admin do
      role { :admin }
    end

    trait :reader do
      role { :reader }
    end
  end
end
