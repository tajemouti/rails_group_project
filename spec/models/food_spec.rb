require 'rails_helper'

RSpec.describe Food, type: :model do
  let(:user) { User.create!(name: 'Chef Nora', email: 'nora@example.com', password: 'password123') }

  subject(:food) do
    described_class.new(
      food: 'Extra Virgin Olive Oil',
      measurement_unit: 'tbsp',
      price: 3,
      quantity: 5,
      user: user
    )
  end

  it 'is valid with valid attributes' do
    expect(food).to be_valid
  end

  it 'requires food name, measurement_unit, price, and quantity' do
    food.food = nil
    expect(food).not_to be_valid

    food.food = 'Olive Oil'
    food.price = -1
    expect(food).not_to be_valid

    food.price = 3
    food.quantity = -2
    expect(food).not_to be_valid
  end

  it 'reports in_stock? accurately' do
    expect(food.in_stock?).to be(true)
    food.quantity = 0
    expect(food.in_stock?).to be(false)
  end

  it 'searches by name case-insensitively' do
    food.save!
    user.foods.create!(food: 'Saffron Threads', measurement_unit: 'tsp', price: 8, quantity: 1)

    expect(user.foods.search_by_name('olive')).to contain_exactly(food)
  end
end
