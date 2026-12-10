require 'rails_helper'

RSpec.describe 'Authorization and Demo Session', type: :request do
  let(:owner) { User.create!(name: 'Chef Owner', email: 'owner@example.com', password: 'password123') }
  let(:other_user) { User.create!(name: 'Chef Other', email: 'other@example.com', password: 'password123') }

  let!(:public_recipe) do
    owner.recipes.create!(
      name: 'Public Tagine',
      preparation_time: 15,
      cooking_time: 40,
      description: 'Fragrant saffron tagine.',
      public: true
    )
  end

  let!(:private_recipe) do
    owner.recipes.create!(
      name: 'Secret Tart',
      preparation_time: 20,
      cooking_time: 25,
      description: 'Private family recipe.',
      public: false
    )
  end

  let!(:owner_food) do
    owner.foods.create!(food: 'Saffron', measurement_unit: 'tsp', price: 8, quantity: 2)
  end

  it 'allows guests to browse public recipes and view public recipe details' do
    get public_recipes_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include('Public Tagine')
    expect(response.body).not_to include('Secret Tart')

    get recipe_path(public_recipe)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include('Public Tagine')
  end

  it 'blocks guests from viewing private recipes or pantry inventory' do
    get recipe_path(private_recipe)
    expect(response).to redirect_to(root_path)

    get foods_path
    expect(response).to redirect_to(new_user_session_path)
  end

  it 'prevents another user from modifying or deleting someone else food or recipe' do
    sign_in other_user

    expect do
      delete food_path(owner_food)
    end.not_to change(Food, :count)
    expect(response).to redirect_to(root_path)

    expect do
      delete recipe_path(public_recipe)
    end.not_to change(Recipe, :count)
    expect(response).to redirect_to(root_path)

    patch toggle_public_recipe_path(public_recipe)
    expect(public_recipe.reload.public).to be(true)
  end

  it 'signs visitors into the seeded demo chef account via POST /demo_session' do
    post demo_session_path
    expect(response).to redirect_to(recipes_path)
    expect(User.find_by(email: DemoAccountSeeder::DEMO_EMAIL)).to be_present
  end
end
