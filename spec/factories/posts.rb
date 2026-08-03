FactoryBot.define do
  factory :post do
    # Faker::Lorem.sentence generates a realistic-looking sentence.
    # We strip the trailing period to avoid issues with parameterize.
    title { Faker::Lorem.sentence(word_count: 5).chomp('.') }
    body  { Faker::Lorem.paragraphs(number: 3).join("\n\n") }
    # Posts are published by default in tests (most test scenarios need published posts)
    status { :published }
    published_at { Time.current }
    # user association — FactoryBot will automatically create a User if not provided.
    # This is "implicit association creation": just reference the association by name.
    user

    # ============================================================
    # Traits — variations on the base factory
    # ============================================================
    trait :draft do
      status { :draft }
      published_at { nil }
    end

    trait :published do
      status { :published }
      published_at { Time.current }
    end

    # :with_image — attaches a test image using Active Storage.
    # Uses `after(:create)` because Active Storage requires a persisted record.
    # The image file at spec/fixtures/files/test_image.jpg must exist.
    #
    # WHY after(:create) not after(:build)?
    # Active Storage associations require the record to have an ID to link to.
    # build creates an in-memory object without an ID, so attachment fails.
    # create saves to DB first (gives an ID), then attaches.
    trait :with_image do
      after(:create) do |post|
        post.featured_image.attach(
          io: Rails.root.join('spec/fixtures/files/test_image.jpg').open,
          filename: 'test_image.jpg',
          content_type: 'image/jpeg'
        )
      end
    end
  end
end
