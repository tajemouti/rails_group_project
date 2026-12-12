require 'rails_helper'

RSpec.describe 'General Shopping List', type: :request do
  let(:user) { User.create!(name: 'Chef Alex', email: 'alex@example.com', password: 'password123') }

  before do
    sign_in user
    rice = user.foods.create!(food: 'Arborio Rice', measurement_unit: 'cups', price: 4, quantity: 1)
    recipe = user.recipes.create!(
      name: 'Wild Risotto',
      preparation_time: 15,
      cooking_time: 30,
      description: 'Creamy risotto.'
    )
    recipe.recipe_foods.create!(food: rice, quantity: 4)
  end

  it 'renders the HTML shopping list with missing items and estimated cost' do
    get general_shopping_list_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include('Arborio Rice')
    expect(response.body).to include('12 DH')
  end

  it 'exports accurate CSV at /general_shopping_list.csv' do
    get general_shopping_list_path(format: :csv)
    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq('text/csv')
    expect(response.body).to include('Arborio Rice,3,cups,1,4,4,12')
  end
end
