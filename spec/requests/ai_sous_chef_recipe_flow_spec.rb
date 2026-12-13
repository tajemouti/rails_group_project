require 'rails_helper'

RSpec.describe 'AI Sous-Chef Generate & Save Recipe Flow', type: :request do
  let(:turbo_headers) { { 'ACCEPT' => 'text/vnd.turbo-stream.html' } }
  let(:fake_photo) do
    instance_double(
      RecipePhotoFetcher,
      call: {
        image_url: 'https://example.com/dish.jpg',
        alternatives: ['https://example.com/dish.jpg', 'https://example.com/dish-2.jpg']
      }
    )
  end

  before do
    allow(ENV).to receive(:fetch).and_call_original
    allow(ENV).to receive(:fetch).with('GEMINI_API_KEY', '').and_return('')
    allow(RecipePhotoFetcher).to receive(:new).and_return(fake_photo)
  end

  it 'renders the trilingual Recipe Preview & Approval card and supports Regenerate' do
    post generate_recipe_ai_sous_chef_path(locale: 'fr'),
         params: { focus: 'tajine agneau pruneaux' },
         headers: turbo_headers

    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq('text/vnd.turbo-stream.html')
    expect(response.body).to include('https://example.com/dish.jpg')
    expect(response.body).to include('EN · FR · AR')
    expect(response.body).to include('data-auth-gate="true"')

    post generate_recipe_ai_sous_chef_path(locale: 'fr'),
         params: {
           focus: 'tajine agneau pruneaux',
           variation: 1,
           avoid_title: 'Poêlée tajine agneau pruneaux aux Herbes et Agrumes'
         },
         headers: turbo_headers

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('Épicé au Safran')
  end

  it 'persists trilingual translations and base64 custom photo and switches cleanly across EN/FR/AR' do
    chef = User.create!(name: 'AI Chef', email: 'aichef@example.com', password: 'password123')
    sign_in chef
    data_uri = 'data:image/jpeg;base64,/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAAgGBgcGBQgHBwcJCQgKDBQNDAsLDBkSEw8UHRof'
    translations = {
      en: { name: 'AI Spiced Shakshuka', description: 'Rich skillet.', steps: "Simmer\nPoach" },
      fr: { name: 'Chakchouka IA Épicée', description: 'Poêlée riche.', steps: "Mijoter\nPocher" },
      ar: { name: 'شكشوكة الذكاء الاصطناعي', description: 'مقلاة غنية.', steps: "تسبيك\nطهي" }
    }
    payload = {
      recipe: {
        name: 'AI Spiced Shakshuka', description: 'Rich skillet.', steps: "Simmer\nPoach",
        cuisine: 'Levantine', difficulty: 'Easy', preparation_time: 10, cooking_time: 20,
        servings: 4, public: '1', image_url: data_uri, translations_json: translations.to_json,
        ingredients: [
          {
            name: 'Smoked Harissa', measurement_unit: 'tbsp', price: 4, quantity: 2,
            translations_json: { ar: { name: 'هريسة مدخنة', measurement_unit: 'ملعقة كبيرة' } }.to_json
          }
        ]
      }
    }

    post save_recipe_ai_sous_chef_path, params: payload
    saved = Recipe.find_by!(name: 'AI Spiced Shakshuka')

    expect(response).to redirect_to(recipe_path(saved))
    expect(saved.image_url).to eq(data_uri)

    get recipe_path(saved, locale: 'ar')
    expect(response.body).to include('شكشوكة الذكاء الاصطناعي')
    expect(response.body).to include('هريسة مدخنة')

    get recipe_path(saved, locale: 'fr')
    expect(response.body).to include('Chakchouka IA Épicée')
  end

  it 'returns 422 JSON when saving an invalid recipe payload' do
    chef = User.create!(name: 'AI Chef Invalid', email: 'aichef_invalid@example.com', password: 'password123')
    sign_in chef
    post save_recipe_ai_sous_chef_path(format: :json), params: { recipe: { name: '' } }

    expect(response).to have_http_status(:unprocessable_entity)
    expect(JSON.parse(response.body)['errors']).not_to be_empty
  end
end
