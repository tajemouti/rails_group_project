require 'rails_helper'

RSpec.describe 'Recipe Auto-Deduct Pantry (POST /recipes/:id/cook)', type: :request do
  let(:user) { User.create!(name: 'Chef Cook', email: 'cookdeduct@example.com', password: 'password123') }
  let!(:tomatoes) { user.foods.create!(food: 'Heirloom Tomatoes', measurement_unit: 'pcs', price: 2, quantity: 5) }
  let!(:eggs) { user.foods.create!(food: 'Free-Range Eggs', measurement_unit: 'pcs', price: 1, quantity: 2) }
  let!(:recipe) do
    r = user.recipes.create!(
      name: 'Quick Shakshuka', preparation_time: 10, cooking_time: 15, description: 'Spiced eggs.'
    )
    r.recipe_foods.create!(food: tomatoes, quantity: 2)
    r.recipe_foods.create!(food: eggs, quantity: 4)
    r
  end

  before { sign_in user }

  it 'deducts scaled quantities from pantry and clamps safely at 0' do
    post cook_recipe_path(recipe), params: { servings_multiplier: '1.5' }

    expect(response).to redirect_to(recipe_path(recipe))
    # 5 - ceil(2 * 1.5) = 5 - 3 = 2
    expect(tomatoes.reload.quantity).to eq(2)
    # 2 - ceil(4 * 1.5) = clamped at 0
    expect(eggs.reload.quantity).to eq(0)
  end
end
