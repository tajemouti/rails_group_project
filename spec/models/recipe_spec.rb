require 'rails_helper'

RSpec.describe Recipe, type: :model do
  let(:user) { User.create!(name: 'Chef Marco', email: 'marco@example.com', password: 'password123') }

  subject(:recipe) do
    described_class.new(
      name: 'Tuscan Rosemary Focaccia',
      preparation_time: 20,
      cooking_time: 25,
      description: 'Airy olive oil flatbread with garden rosemary.',
      cuisine: 'Italian',
      difficulty: 'Easy',
      servings: 6,
      image_key: 'focaccia',
      steps: "Mix dough\nRest 1 hour\nBake at 220C",
      public: true,
      user: user
    )
  end

  it 'is valid with valid attributes' do
    expect(recipe).to be_valid
  end

  it 'validates servings range and allows custom cuisines' do
    recipe.servings = 0
    expect(recipe).not_to be_valid

    recipe.servings = 4
    recipe.cuisine = ''
    expect(recipe).not_to be_valid

    recipe.cuisine = 'Peruvian'
    expect(recipe).to be_valid
  end

  it 'computes total_time, step_list, and image_path' do
    expect(recipe.total_time).to eq(45)
    expect(recipe.step_list).to eq(['Mix dough', 'Rest 1 hour', 'Bake at 220C'])
    expect(recipe.image_path).to eq('/images/recipes/focaccia.jpg')
  end

  it 'calculates total_price from recipe_foods' do
    recipe.save!
    flour = user.foods.create!(food: 'Flour', measurement_unit: 'cups', price: 2, quantity: 2)
    oil = user.foods.create!(food: 'Olive Oil', measurement_unit: 'tbsp', price: 3, quantity: 1)
    recipe.recipe_foods.create!(food: flour, quantity: 4)
    recipe.recipe_foods.create!(food: oil, quantity: 2)

    expect(recipe.total_price).to eq(14)
  end
end
