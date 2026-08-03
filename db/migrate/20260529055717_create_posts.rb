class CreatePosts < ActiveRecord::Migration[8.1]
  def change
    create_table :posts do |t|
      t.string :title
      t.text :body
      # status stored as integer for efficiency (see Post model enum definition)
      t.integer :status, default: 0, null: false
      # slug is the URL-friendly version of the title (e.g., "hello-world")
      # Used instead of id in URLs for readability and SEO
      t.string :slug
      t.datetime :published_at
      t.references :user, null: false, foreign_key: true

      t.timestamps
    end

    # Unique index on slug — prevents duplicate URLs and enables fast slug lookups
    # Rails uses this for `find_by!(slug: params[:slug])` in PostsController
    add_index :posts, :slug, unique: true

    # Index on status — enables fast queries for published posts:
    # `Post.published` generates WHERE status = 1, this index makes it O(log n)
    add_index :posts, :status
  end
end
