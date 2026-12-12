class CreateMealPlanEntries < ActiveRecord::Migration[7.2]
  def change
    create_table :meal_plan_entries do |t|
      t.references :user, null: false, foreign_key: true
      t.references :recipe, null: false, foreign_key: true
      t.integer :day_of_week, null: false
      t.string :meal_slot, null: false, default: 'dinner'
      t.decimal :servings_multiplier, precision: 4, scale: 2, null: false, default: 1.0

      t.timestamps
    end

    add_index :meal_plan_entries, %i[user_id day_of_week meal_slot]
  end
end
