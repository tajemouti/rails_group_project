class DecoupleRecipeFoodsFromFoods < ActiveRecord::Migration[7.2]
  def up
    change_column_null :recipe_foods, :food_id, true
    add_column :recipe_foods, :ingredient_name, :string
    add_column :recipe_foods, :measurement_unit, :string, default: 'pcs', null: false
    add_column :recipe_foods, :unit_price, :decimal, precision: 10, scale: 2, default: 0, null: false
    add_column :recipe_foods, :translations, :jsonb, default: {}, null: false

    if foreign_key_exists?(:recipe_foods, :foods)
      remove_foreign_key :recipe_foods, :foods
    end
    add_foreign_key :recipe_foods, :foods, on_delete: :nullify

    execute <<~SQL.squish
      UPDATE recipe_foods
      SET ingredient_name = foods.food,
          measurement_unit = foods.measurement_unit,
          unit_price = foods.price,
          translations = COALESCE(foods.translations, '{}'::jsonb)
      FROM foods
      WHERE recipe_foods.food_id = foods.id
    SQL
  end

  def down
    if foreign_key_exists?(:recipe_foods, :foods)
      remove_foreign_key :recipe_foods, :foods
    end
    add_foreign_key :recipe_foods, :foods
    remove_column :recipe_foods, :translations
    remove_column :recipe_foods, :unit_price
    remove_column :recipe_foods, :measurement_unit
    remove_column :recipe_foods, :ingredient_name
    change_column_null :recipe_foods, :food_id, false
  end
end
