require 'rails_helper'

RSpec.describe 'Reactive Scaling, Voice Cook Mode, Conversational AI Chat & 3D Chef Icons', type: :request do
  let!(:demo_user) { DemoAccountSeeder.seed_all! }

  describe 'AI Sous-Chef conversational chat endpoint' do
    it 'strictly rejects empty prompts with 422 and never generates a random recipe' do
      post chat_ai_sous_chef_path, params: { message: '   ' }, headers: { 'ACCEPT' => 'application/json' }
      expect(response).to have_http_status(:unprocessable_entity)
      body = JSON.parse(response.body)
      expect(body['error']).to be_present
      expect(body['suggestedDish']).to be_nil
    end

    it 'returns a contextual conversational reply using user question and history' do
      fake_service = instance_double(
        AiSousChefChatService,
        call: { reply: 'Mix 1 cup milk with 1 tbsp lemon juice for buttermilk.', source: 'ai', locale: 'en' }
      )
      allow(AiSousChefChatService).to receive(:new).and_return(fake_service)

      post chat_ai_sous_chef_path,
           params: {
             message: 'What can I substitute for buttermilk?',
             history: [{ role: 'user', content: 'Hi chef' }]
           },
           headers: { 'ACCEPT' => 'application/json' }

      expect(response).to have_http_status(:ok)
      body = JSON.parse(response.body)
      expect(body['reply']).to include('milk')
      expect(body['source']).to eq('ai')
    end
  end

  describe 'Reactive scaling & Cook Mode voice/backdrop markup on /recipes/:id' do
    it 'renders base MAD price, prep/cook data attributes, culinary backdrop, and TTS controls' do
      recipe = demo_user.recipes.first
      get recipe_path(recipe)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('data-base-price-mad=')
      expect(response.body).to include('data-base-prep=')
      expect(response.body).to include('data-base-cook=')
      expect(response.body).to include('cook-mode-culinary-pattern')
      expect(response.body).to include('click->cook-mode#toggleReadAloud')
      expect(response.body).to include('data-cook-mode-timer-done-speech-value=')
    end
  end

  describe '3D Chef favicon and PWA PNG icons' do
    it 'provides valid non-zero 3D Chef SVG favicon and PNG icons' do
      expect(File.read(Rails.root.join('public/favicon.svg'))).to include('chefToque')
      %w[public/icon-192.png public/icon-512.png public/apple-touch-icon.png].each do |rel|
        path = Rails.root.join(rel)
        expect(File.exist?(path)).to be(true)
        expect(File.size(path)).to be > 1000
      end
    end
  end
end
