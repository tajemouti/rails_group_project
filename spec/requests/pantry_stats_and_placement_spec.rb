require 'rails_helper'

RSpec.describe 'Live Pantry Stats & AI Sous-Chef Placement', type: :request do
  let(:user) { User.create!(name: 'Chef Live', email: 'livepantry@example.com', password: 'password123') }
  let(:turbo_headers) { { 'ACCEPT' => 'text/vnd.turbo-stream.html' } }

  before { sign_in user }

  it 'updates #pantry_stats immediately via Turbo Stream on PATCH /foods/:id' do
    stocked = user.foods.create!(food: 'Olive Oil', measurement_unit: 'tbsp', price: 2, quantity: 3)
    empty = user.foods.create!(food: 'Saffron', measurement_unit: 'tsp', price: 8, quantity: 0)

    patch food_path(empty), params: { food: { quantity: 2 } }, headers: turbo_headers

    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq('text/vnd.turbo-stream.html')
    expect(response.body).to include('turbo-stream action="replace" target="pantry_stats"')
    expect(response.body).to include('2 In Stock')
    expect(response.body).to include('0 Out of Stock')
    expect(stocked.reload.quantity).to eq(3)
  end

  it 'renders AI Sous-Chef & 3D ethereal avatar on /public_recipes and /recipes, but not on /foods' do
    get public_recipes_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include('id="ai_sous_chef_result"')
    expect(response.body).to include('ethereal-stage')
    expect(response.body).to include('mobile-drawer')
    expect(response.body).to include('h-[100dvh]')

    get recipes_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include('id="ai_sous_chef_result"')
    expect(response.body).to include('ethereal-stage')

    get foods_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include('id="pantry_stats"')
    expect(response.body).not_to include('id="ai_sous_chef_result"')
  end
end
