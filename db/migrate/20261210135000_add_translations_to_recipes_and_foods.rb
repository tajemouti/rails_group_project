class AddTranslationsToRecipesAndFoods < ActiveRecord::Migration[7.2]
  def change
    add_column :recipes, :translations, :jsonb, default: {}, null: false
    add_column :foods, :translations, :jsonb, default: {}, null: false
  end
end
