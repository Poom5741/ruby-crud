# db/seeds.rb — Development seed data for the Rails Blog application
#
# PURPOSE:
# Seeds provide realistic starting data so you can log in and explore the app
# immediately after setup. Without seeds, the app starts empty (no posts, no users).
#
# IDEMPOTENCY:
# Seeds use `find_or_create_by!` throughout to be idempotent — safe to run
# multiple times without creating duplicates. Running `rails db:seed` twice
# produces the same result as running it once.
# This is critical for teams where multiple developers run seeds, and for
# CI pipelines that reset and re-seed the database.
#
# Post titles are fixed strings (not Faker) so that find_or_create_by!(title:)
# can look them up deterministically on repeated runs.
#
# USAGE:
#   docker compose exec web bundle exec rails db:seed
#   docker compose exec web bundle exec rails db:reset  # drop + create + migrate + seed
#
# FAKER:
# Faker generates realistic-looking fake data (body text, comments).
# It's in the Gemfile under group :development, :test so it's available here.

puts '== Seeding database =='

# ============================================================
# Users
# ============================================================
# We create two users: one admin (can manage posts/categories in admin panel)
# and one reader (can browse and comment only).
#
# find_or_create_by! looks up a record by the given attributes.
# If found, returns it. If not found, creates it.
# The block sets attributes that are only applied on CREATE (not lookup).
# `!` raises ActiveRecord::RecordInvalid on validation failure.

admin = User.find_or_create_by!(email: 'admin@example.com') do |u|
  u.name     = 'Admin User'
  u.password = 'password123'
  u.role     = :admin
end
puts "  Admin user: #{admin.email} (#{admin.role})"

reader = User.find_or_create_by!(email: 'reader@example.com') do |u|
  u.name     = 'Reader User'
  u.password = 'password123'
  u.role     = :reader
end
puts "  Reader user: #{reader.email} (#{reader.role})"

# ============================================================
# Categories
# ============================================================
# Categories are used to organise posts via the Categorization join model.
# A post can belong to multiple categories; each category can have many posts.

category_names = ['Technology', 'Ruby', 'Rails', 'Web Development', 'Tutorial', 'Opinion']

categories = category_names.map do |name|
  category = Category.find_or_create_by!(name: name) do |c|
    c.description = "Posts about #{name.downcase} in web development."
  end
  puts "  Category: #{category.name}"
  category
end

# ============================================================
# Posts (10 published + 5 draft)
# ============================================================
# Fixed titles are used as the idempotency key for find_or_create_by!.
# Body text uses Faker but is only generated on first create, not on re-runs.
#
# CATEGORIZATIONS:
# Posts are assigned specific categories (not random) so re-runs don't add duplicates.

posts_data = [
  # Published posts — have published_at set
  { title: 'Getting Started with Ruby on Rails 8',        status: :published, days_ago: 28, category_indices: [0, 2] },
  { title: 'Understanding MVC Architecture',              status: :published, days_ago: 25, category_indices: [0, 3] },
  { title: 'Active Record Associations Deep Dive',        status: :published, days_ago: 22, category_indices: [1, 2] },
  { title: 'Devise Authentication in Rails',              status: :published, days_ago: 20, category_indices: [2, 4] },
  { title: 'Pundit Authorization Patterns',               status: :published, days_ago: 17, category_indices: [2, 4] },
  { title: 'Building a REST API with Rails',              status: :published, days_ago: 14,
    category_indices: [0, 2, 3] },
  { title: 'Hotwire and Turbo Streams Explained',         status: :published, days_ago: 11, category_indices: [2, 3] },
  { title: 'Testing Rails Apps with RSpec',               status: :published, days_ago:  8, category_indices: [2, 4] },
  { title: 'Active Storage and Image Processing',         status: :published, days_ago:  5, category_indices: [2, 0] },
  { title: 'My Experience Learning Ruby After Python',    status: :published, days_ago:  2, category_indices: [1, 5] },
  # Draft posts — no published_at
  { title: 'Introduction to Stimulus JavaScript',         status: :draft,     days_ago: nil, category_indices: [2, 3] },
  { title: 'Deploying Rails to Fly.io',                   status: :draft,     days_ago: nil, category_indices: [0, 2] },
  { title: 'Background Jobs with Solid Queue',            status: :draft,     days_ago: nil, category_indices: [2, 0] },
  { title: 'Rails Caching Strategies',                    status: :draft,     days_ago: nil, category_indices: [2, 4] },
  { title: 'The Rails Way: Convention Over Configuration', status: :draft, days_ago: nil, category_indices: [2, 5] }
].freeze

puts "\n== Creating posts =="

posts_data.each do |data|
  post = Post.find_or_create_by!(title: data[:title]) do |p|
    p.user         = admin
    p.body         = Faker::Lorem.paragraphs(number: 4).join("\n\n")
    p.status       = data[:status]
    p.published_at = data[:days_ago]&.days&.ago
  end

  # Assign fixed categories — only if post has none (guards against re-runs)
  post.categories = data[:category_indices].map { |i| categories[i] } if post.categories.empty?

  status_label = post.published? ? 'published' : 'draft'
  puts "  Post [#{status_label}]: #{post.title}"

  # Add comments from reader user — fixed text for idempotency
  5.times do |j|
    Comment.find_or_create_by!(post: post, body: "Seed comment #{j + 1} on '#{post.title[0..20]}'") do |c|
      c.user = reader
    end
  end
end

# ============================================================
# Summary
# ============================================================
puts "\n== Seed complete =="
puts "  Users:      #{User.count}"
puts "  Categories: #{Category.count}"
puts "  Posts:      #{Post.count} (#{Post.published.count} published, #{Post.draft.count} draft)"
puts "  Comments:   #{Comment.count}"
puts "\nLogin credentials:"
puts '  Admin:  admin@example.com  / password123'
puts '  Reader: reader@example.com / password123'
