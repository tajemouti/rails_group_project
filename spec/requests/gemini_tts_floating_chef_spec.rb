require 'rails_helper'

RSpec.describe 'Unified Gemini 2.5 Flash, Hybrid TTS & Floating-Hat 3D Chef Branding', type: :request do
  describe 'GeminiClient unified gemini-3.5-flash-lite integration' do
    it 'uses gemini-3.5-flash-lite for chat and logs structured error on upstream failure' do
      allow(GeminiClient).to receive(:api_key).and_return('test-key')
      failed_res = instance_double(Net::HTTPUnauthorized, code: '401', body: 'API key not valid')
      allow(failed_res).to receive(:is_a?).with(Net::HTTPSuccess).and_return(false)
      allow(GeminiClient).to receive(:post_request).and_return(failed_res)
      allow(Rails.logger).to receive(:error)

      result = AiSousChefChatService.new(message: 'Hello chef', locale: :ar).call

      expect(result[:source]).to eq('status')
      expect(Rails.logger).to have_received(:error).with(/\[AI Sous-Chef\] model=gemini-3\.5-flash-lite status=401/)
    end

    it 'routes full recipe generation through GeminiClient and parses trilingual JSON' do
      allow(GeminiClient).to receive(:configured?).and_return(true)
      tabbouleh_json = {
        cuisine: 'Levantine',
        difficulty: 'Easy',
        preparation_time: 15,
        cooking_time: 0,
        servings: 4,
        image_search_query: 'lebanese tabbouleh parsley salad',
        translations: {
          en: { name: 'Fresh Tabbouleh', description: 'Crisp herb salad.', steps: ['Chop parsley finely.'] },
          fr: { name: 'Taboulé Frais', description: 'Salade aux herbes.', steps: ['Hacher le persil.'] },
          ar: { name: 'تبولة طازجة', description: 'سلطة بقدونس منعشة.', steps: ['افرم البقدونس ناعماً.'] }
        },
        ingredients: [
          {
            name: 'Fresh Parsley', measurement_unit: 'bunch', price: 3, quantity: 2,
            translations: { ar: { name: 'بقدونس طازج', measurement_unit: 'حزمة' } }
          }
        ]
      }.to_json
      allow(GeminiClient).to receive(:generate_text).and_return(tabbouleh_json)

      stub_fetcher = Class.new do
        def initialize(*); end
        def call = { image_url: '/images/recipes/default-dish.jpg', alternatives: ['/images/recipes/default-dish.jpg'] }
      end

      draft = AiRecipeGeneratorService.new(prompt: 'Tabbouleh', locale: :ar, photo_fetcher: stub_fetcher).call
      expect(draft[:source]).to eq('ai')
      expect(draft[:name]).to eq('تبولة طازجة')
      expect(draft[:cooking_time]).to eq(0)
    end
  end

  describe 'GET /tts hybrid speech endpoint' do
    it 'rejects blank or overly long text with 422' do
      get tts_path(lang: 'ar', text: '   ')
      expect(response).to have_http_status(:unprocessable_entity)

      get tts_path(lang: 'ar', text: 'a' * 501)
      expect(response).to have_http_status(:unprocessable_entity)
    end

    it 'streams audio/mpeg with public caching when upstream succeeds' do
      allow_any_instance_of(TtsController).to receive(:fetch_tts_audio).and_return("ID3\x03\x00fake-mp3")

      get tts_path(lang: 'ar', text: 'انتهى الوقت')
      expect(response).to have_http_status(:ok)
      expect(response.media_type).to eq('audio/mpeg')
      expect(response.headers['Cache-Control']).to include('max-age=86400')
    end
  end

  describe 'Floating-Hat 3D Chef branding & ?v=3 icons' do
    it 'renders inline floating-hat 3D Chef logo and ?v=3 favicon/manifest assets' do
      DemoAccountSeeder.seed_all!
      get public_recipes_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('data-brand-logo="floating-chef"')
      expect(response.body).to include('/favicon.svg?v=3')
      expect(response.body).to include('/manifest.webmanifest?v=3')
      expect(File.size(Rails.root.join('public/favicon.ico'))).to be > 100
    end
  end
end
