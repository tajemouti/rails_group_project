require 'rails_helper'

RSpec.describe 'Pantry Bulk Delete', type: :request do
  let(:owner) { User.create!(name: 'Chef Bulk', email: 'bulk@example.com', password: 'password123') }
  let(:other) { User.create!(name: 'Chef Other', email: 'otherbulk@example.com', password: 'password123') }

  let!(:f1) { owner.foods.create!(food: 'Cumin', measurement_unit: 'tsp', price: 2, quantity: 3) }
  let!(:f2) { owner.foods.create!(food: 'Coriander', measurement_unit: 'tsp', price: 2, quantity: 1) }
  let!(:f3) { owner.foods.create!(food: 'Paprika', measurement_unit: 'tsp', price: 3, quantity: 2) }
  let!(:other_food) { other.foods.create!(food: 'Cardamom', measurement_unit: 'tsp', price: 5, quantity: 1) }

  before { sign_in owner }

  it 'deletes only selected foods owned by current_user while preserving decoupled recipe_foods' do
    recipe = owner.recipes.create!(
      name: 'Spiced Mix', preparation_time: 5, cooking_time: 10, description: 'Quick spice oil.'
    )
    recipe.recipe_foods.create!(food: f1, quantity: 2)

    delete bulk_destroy_foods_path, params: { food_ids: [f1.id, f2.id, other_food.id] }

    expect(response).to redirect_to(foods_path)
    expect(Food.exists?(f1.id)).to be(false)
    expect(Food.exists?(f2.id)).to be(false)
    expect(Food.exists?(f3.id)).to be(true)
    expect(Food.exists?(other_food.id)).to be(true)
    expect(recipe.recipe_foods.count).to eq(1)
    expect(recipe.recipe_foods.first.food_id).to be_nil
    expect(recipe.recipe_foods.first.ingredient_name).to eq('Cumin')
  end
end
