class EnhanceCulinaryModelsAndIndexes < ActiveRecord::Migration[7.2]
  def change
    change_table :recipes, bulk: true do |t|
      t.string :cuisine, default: 'Mediterranean', null: false
      t.string :difficulty, default: 'Medium', null: false
      t.integer :servings, default: 4, null: false
      t.string :image_key
      t.text :steps
    end

    add_column :foods, :quantity, :integer, default: 1, null: false

    add_index :recipes, %i[public updated_at]
    add_index :recipes, %i[user_id updated_at]
    add_index :recipes, :cuisine
    add_index :recipes, :difficulty
    add_index :foods, %i[user_id food]
    add_index :recipe_foods, %i[recipe_id food_id], unique: true
  end
end
