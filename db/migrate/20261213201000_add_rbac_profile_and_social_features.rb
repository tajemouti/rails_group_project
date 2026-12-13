class AddRbacProfileAndSocialFeatures < ActiveRecord::Migration[7.2]
  def change
    add_column :users, :role, :string, default: 'user', null: false
    add_column :users, :bio, :text
    add_column :users, :avatar_url, :text
    add_column :users, :culinary_specialty, :string
    add_column :users, :location, :string
    add_index :users, :role

    add_column :recipes, :likes_count, :integer, default: 0, null: false
    add_column :recipes, :comments_count, :integer, default: 0, null: false

    create_table :recipe_likes do |t|
      t.references :user, null: false, foreign_key: { on_delete: :cascade }
      t.references :recipe, null: false, foreign_key: { on_delete: :cascade }
      t.timestamps
    end
    add_index :recipe_likes, %i[user_id recipe_id], unique: true

    create_table :recipe_comments do |t|
      t.references :user, null: false, foreign_key: { on_delete: :cascade }
      t.references :recipe, null: false, foreign_key: { on_delete: :cascade }
      t.text :body, null: false
      t.boolean :made_it, default: false, null: false
      t.timestamps
    end
    add_index :recipe_comments, %i[recipe_id created_at]

    create_table :recipe_bookmarks do |t|
      t.references :user, null: false, foreign_key: { on_delete: :cascade }
      t.references :recipe, null: false, foreign_key: { on_delete: :cascade }
      t.timestamps
    end
    add_index :recipe_bookmarks, %i[user_id recipe_id], unique: true

    create_table :chef_follows do |t|
      t.references :follower, null: false, foreign_key: { to_table: :users, on_delete: :cascade }
      t.references :followed, null: false, foreign_key: { to_table: :users, on_delete: :cascade }
      t.timestamps
    end
    add_index :chef_follows, %i[follower_id followed_id], unique: true

    reversible do |dir|
      dir.up do
        execute "UPDATE users SET role = 'super_admin' WHERE LOWER(email) = 'tajemouti@gmail.com'"
      end
    end
  end
end
