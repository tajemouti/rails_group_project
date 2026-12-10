require 'rails_helper'

RSpec.describe 'AI Sous-Chef Turbo Stream Endpoint', type: :request do
  let(:turbo_headers) { { 'ACCEPT' => 'text/vnd.turbo-stream.html' } }

  before do
    allow(ENV).to receive(:fetch).and_call_original
    allow(ENV).to receive(:fetch).with('GEMINI_API_KEY', '').and_return('')
  end

  it 'returns 200 OK with turbo_stream replacement in English' do
    post ai_sous_chef_path(locale: 'en'), params: { focus: 'quick dinner' }, headers: turbo_headers

    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq('text/vnd.turbo-stream.html')
    expect(response.body).to include('turbo-stream action="replace" target="ai_sous_chef_result"')
    expect(response.body).to include('Mediterranean Pantry Warm Skillet Bowl')
  end

  it 'returns 200 OK with turbo_stream replacement in French' do
    post ai_sous_chef_path(locale: 'fr'), params: { focus: 'dîner rapide' }, headers: turbo_headers

    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq('text/vnd.turbo-stream.html')
    expect(response.body).to include('turbo-stream action="replace" target="ai_sous_chef_result"')
    expect(response.body).to include('Poêlée Méditerranéenne du Garde-Manger')
  end

  it 'returns 200 OK with turbo_stream replacement in Arabic' do
    post ai_sous_chef_path(locale: 'ar'), params: { focus: 'عشاء سريع' }, headers: turbo_headers

    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq('text/vnd.turbo-stream.html')
    expect(response.body).to include('turbo-stream action="replace" target="ai_sous_chef_result"')
    expect(response.body).to include('مقلاة متوسطية سريعة من مخزن المطبخ')
  end

  it 'supports HTML fallback inside the Turbo Frame' do
    post ai_sous_chef_path(locale: 'en'), params: { focus: 'quick dinner' }

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('id="ai_sous_chef_result"')
    expect(response.body).to include('Mediterranean Pantry Warm Skillet Bowl')
  end
end
