class CreateCategories < ActiveRecord::Migration[8.1]
  def change
    create_table :categories do |t|
      t.string :name
      t.string :slug
      t.text :description

      t.timestamps
    end

    # Both slug and name need unique indexes:
    # - slug: used in URLs, must be unique
    # - name: displayed in UI, duplicates would confuse users
    add_index :categories, :slug, unique: true
    add_index :categories, :name, unique: true
  end
end
