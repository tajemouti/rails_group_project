class ChangeRecipeImageUrlToText < ActiveRecord::Migration[7.2]
  def up
    change_column :recipes, :image_url, :text
  end

  def down
    change_column :recipes, :image_url, :string
  end
end
