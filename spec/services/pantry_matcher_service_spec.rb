require 'rails_helper'

RSpec.describe PantryMatcherService do
  let(:user) { User.create!(name: 'Chef Match', email: 'matcher@example.com', password: 'password123') }

  it 'computes matched_count, missing_count, and readiness_percent accurately' do
    oil = user.foods.create!(food: 'Olive Oil', measurement_unit: 'tbsp', price: 2, quantity: 5)
    garlic = user.foods.create!(food: 'Garlic', measurement_unit: 'cloves', price: 1, quantity: 4)
    saffron = user.foods.create!(food: 'Saffron', measurement_unit: 'tsp', price: 8, quantity: 0)

    ready_recipe = user.recipes.create!(
      name: 'Garlic Oil', preparation_time: 5, cooking_time: 5, description: 'Infused oil.'
    )
    ready_recipe.recipe_foods.create!(food: oil, quantity: 2)
    ready_recipe.recipe_foods.create!(food: garlic, quantity: 2)

    partial_recipe = user.recipes.create!(
      name: 'Saffron Oil', preparation_time: 5, cooking_time: 5, description: 'Golden oil.'
    )
    partial_recipe.recipe_foods.create!(food: oil, quantity: 2)
    partial_recipe.recipe_foods.create!(food: saffron, quantity: 1)

    matches = described_class.new(user).match_all([ready_recipe, partial_recipe])

    expect(matches[ready_recipe.id].ready?).to be(true)
    expect(matches[ready_recipe.id].readiness_percent).to eq(100)
    expect(matches[partial_recipe.id].ready?).to be(false)
    expect(matches[partial_recipe.id].missing_count).to eq(1)
    expect(matches[partial_recipe.id].readiness_percent).to eq(50)
  end
end
