require 'rails_helper'

RSpec.describe 'Health Endpoint', type: :request do
  it 'returns 200 OK with CORS headers and JSON status for GET /health' do
    get '/health'

    expect(response).to have_http_status(:ok)
    expect(response.headers['Access-Control-Allow-Origin']).to eq('*')
    expect(JSON.parse(response.body)).to eq('status' => 'ok', 'app' => 'recipe-atelier')
  end

  it 'returns 200 OK with CORS headers for OPTIONS /health preflight' do
    options '/health'

    expect(response).to have_http_status(:ok)
    expect(response.headers['Access-Control-Allow-Origin']).to eq('*')
    expect(response.headers['Access-Control-Allow-Methods']).to include('GET')
  end
end
