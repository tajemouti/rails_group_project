require 'rails_helper'

RSpec.describe RecipePersisterService do
  let(:user) { User.create!(name: 'Chef Persist', email: 'persist@example.com', password: 'password123') }
  let!(:existing_oil) do
    user.foods.create!(food: 'Extra Virgin Olive Oil', measurement_unit: 'tbsp', price: 2, quantity: 5)
  end

  let(:valid_params) do
    {
      name: 'Moroccan Lamb & Prune Tagine',
      description: 'Slow-braised spiced lamb with caramelized prunes.',
      steps: "Brown lamb\nSimmer with spices\nAdd prunes",
      cuisine: 'Moroccan',
      difficulty: 'Medium',
      preparation_time: 20,
      cooking_time: 75,
      servings: 4,
      public: '1',
      image_url: 'https://example.com/lamb-tagine.jpg',
      ingredients: [
        { name: 'extra virgin olive oil', measurement_unit: 'tbsp', price: 2, quantity: 3 },
        { name: 'Lamb Shoulder', measurement_unit: 'g', price: 12, quantity: 2 }
      ]
    }
  end

  it 'atomically creates Recipe, reuses existing Food case-insensitively, and creates new Food & RecipeFoods' do
    recipe = described_class.new(user: user, params: valid_params).call

    expect(recipe).to be_persisted
    expect(recipe.public).to be(true)
    expect(recipe.image_url).to eq('https://example.com/lamb-tagine.jpg')
    expect(user.foods.count).to eq(2)
    expect(recipe.recipe_foods.count).to eq(2)
    expect(recipe.foods).to include(existing_oil)
  end

  it 'rolls back the entire transaction when an ingredient or recipe attribute is invalid' do
    invalid_params = valid_params.merge(
      ingredients: [
        { name: 'Valid Spice', measurement_unit: 'tsp', price: 3, quantity: 1 },
        { name: '', measurement_unit: 'tsp', price: 3, quantity: 1 }
      ]
    )

    expect do
      described_class.new(user: user, params: invalid_params).call
    end.to raise_error(ActiveRecord::RecordInvalid)

    expect(Recipe.count).to eq(0)
    expect(user.foods.count).to eq(1)
    expect(RecipeFood.count).to eq(0)
  end
end
