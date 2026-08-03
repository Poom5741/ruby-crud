FactoryBot.define do
  factory :comment do
    body { Faker::Lorem.paragraph }
    # Implicit association creation: creates a user and post automatically
    user
    post
  end
end
