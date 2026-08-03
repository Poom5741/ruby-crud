class CreateCategorizations < ActiveRecord::Migration[8.1]
  def change
    create_table :categorizations do |t|
      t.references :post, null: false, foreign_key: true
      t.references :category, null: false, foreign_key: true

      t.timestamps
    end

    # Composite unique index: prevents a post from being assigned to the same
    # category twice. The index covers [post_id, category_id] together.
    # Without this, a bug could create duplicate Categorization records.
    add_index :categorizations, %i[post_id category_id], unique: true
  end
end
