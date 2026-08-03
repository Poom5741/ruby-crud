FactoryBot.define do
  factory :categorization do
    # Implicit association creation: FactoryBot creates a post and category
    # automatically when creating a categorization (unless provided).
    post
    category
  end
end
