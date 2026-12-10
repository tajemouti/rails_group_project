require 'rails_helper'

RSpec.describe RecipeFood, type: :model do
  let(:user) { User.create!(name: 'Chef Lea', email: 'lea@example.com', password: 'password123') }
  let(:food) { user.foods.create!(food: 'Garlic', measurement_unit: 'cloves', price: 2, quantity: 5) }
  let(:recipe) do
    user.recipes.create!(
      name: 'Garlic Soup',
      preparation_time: 10,
      cooking_time: 20,
      description: 'Warm roasted garlic broth.',
      servings: 4
    )
  end

  it 'validates positive quantity and uniqueness per recipe' do
    rf = described_class.new(recipe: recipe, food: food, quantity: 0)
    expect(rf).not_to be_valid

    rf.quantity = 3
    expect(rf).to be_valid
    rf.save!
    expect(rf.line_total).to eq(6)

    duplicate = described_class.new(recipe: recipe, food: food, quantity: 2)
    expect(duplicate).not_to be_valid
  end
end
