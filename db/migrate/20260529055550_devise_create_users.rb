# frozen_string_literal: true

class DeviseCreateUsers < ActiveRecord::Migration[8.1]
  def change
    create_table :users do |t|
      ## Database authenticatable
      t.string :email,              null: false, default: ''
      t.string :encrypted_password, null: false, default: ''

      ## Recoverable
      t.string   :reset_password_token
      t.datetime :reset_password_sent_at

      ## Rememberable
      t.datetime :remember_created_at

      ## Custom columns added to Devise's generated migration
      # role: integer enum (0 = reader, 1 = admin). Default 0 means new users
      # are readers. Using integer enum instead of string is memory-efficient
      # and allows easy comparison (user.admin? is just integer comparison).
      t.integer :role, default: 0, null: false

      # name: required for display in comments, admin panel, etc.
      # null: false enforces presence at the database level (belt AND suspenders
      # alongside the Rails validation in user.rb).
      t.string :name, null: false

      t.timestamps null: false
    end

    add_index :users, :email,                unique: true
    add_index :users, :reset_password_token, unique: true
  end
end
