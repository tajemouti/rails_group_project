require 'rails_helper'

RSpec.describe ShoppingListCalculator do
  let(:user) { User.create!(name: 'Chef Sam', email: 'sam@example.com', password: 'password123') }

  it 'aggregates missing quantities across multiple recipes against pantry stock' do
    tomatoes = user.foods.create!(food: 'Heirloom Tomatoes', measurement_unit: 'pcs', price: 2, quantity: 3)
    feta = user.foods.create!(food: 'Greek Feta', measurement_unit: 'pcs', price: 5, quantity: 0)
    salt = user.foods.create!(food: 'Sea Salt', measurement_unit: 'tsp', price: 1, quantity: 10)

    r1 = user.recipes.create!(name: 'Shakshuka', preparation_time: 10, cooking_time: 20, description: 'Eggs in tomato.')
    r2 = user.recipes.create!(name: 'Greek Salad', preparation_time: 10, cooking_time: 0, description: 'Crisp salad.')

    r1.recipe_foods.create!(food: tomatoes, quantity: 4)
    r2.recipe_foods.create!(food: tomatoes, quantity: 3)
    r2.recipe_foods.create!(food: feta, quantity: 2)
    r1.recipe_foods.create!(food: salt, quantity: 2)

    calculator = described_class.new(user)

    expect(calculator.total_items_count).to eq(2)
    expect(calculator.items.map(&:name)).to eq(['Greek Feta', 'Heirloom Tomatoes'])

    tomato_item = calculator.items.find { |i| i.name == 'Heirloom Tomatoes' }
    expect(tomato_item.required_quantity).to eq(7)
    expect(tomato_item.in_pantry).to eq(3)
    expect(tomato_item.missing_quantity).to eq(4)
    expect(tomato_item.total_price).to eq(8)

    # 2 feta * $5 ($10) + 4 tomatoes * $2 ($8) = $18
    expect(calculator.total_cost).to eq(18)

    csv = calculator.to_csv
    expect(csv).to include('Ingredient,Missing Quantity,Unit')
    expect(csv).to include('Heirloom Tomatoes,4,pcs,3,7,2,8')
  end
end
