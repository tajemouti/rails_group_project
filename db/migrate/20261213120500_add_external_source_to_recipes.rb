class AddExternalSourceToRecipes < ActiveRecord::Migration[7.2]
  def change
    add_column :recipes, :external_source, :string
    add_column :recipes, :external_id, :string
    add_index :recipes, :external_source
    add_index :recipes, %i[external_source external_id],
              unique: true,
              where: 'external_source IS NOT NULL AND external_id IS NOT NULL',
              name: 'index_recipes_on_external_source_and_external_id'
  end
end
