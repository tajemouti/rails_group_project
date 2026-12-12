require 'rails_helper'

RSpec.describe 'AI Sous-Chef Generate & Save Recipe Flow', type: :request do
  let(:turbo_headers) { { 'ACCEPT' => 'text/vnd.turbo-stream.html' } }
  let(:fake_photo) do
    instance_double(
      RecipePhotoFetcher,
      call: {
        image_url: 'https://example.com/dish.jpg',
        alternatives: ['https://example.com/dish.jpg', '/images/recipes/tagine.jpg']
      }
    )
  end

  before do
    allow(ENV).to receive(:fetch).and_call_original
    allow(ENV).to receive(:fetch).with('GEMINI_API_KEY', '').and_return('')
    allow(RecipePhotoFetcher).to receive(:new).and_return(fake_photo)
  end

  it 'renders the Recipe Preview & Approval card via Turbo Stream on POST /ai_sous_chef/generate_recipe' do
    post generate_recipe_ai_sous_chef_path(locale: 'fr'),
         params: { focus: 'tajine agneau pruneaux' },
         headers: turbo_headers

    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq('text/vnd.turbo-stream.html')
    expect(response.body).to include('turbo-stream action="replace" target="ai_sous_chef_result"')
    expect(response.body).to include('https://example.com/dish.jpg')
    expect(response.body).to include('Connexion Démo &amp; Enregistrer')
  end

  it 'allows a guest visitor to approve & save a generated recipe under Demo Chef and publish it to Discover' do
    payload = {
      recipe: {
        name: 'AI Spiced Shakshuka Royale',
        description: 'Rich tomato and pepper skillet with poached eggs.',
        steps: "Simmer sauce\nPoach eggs",
        cuisine: 'Levantine',
        difficulty: 'Easy',
        preparation_time: 10,
        cooking_time: 20,
        servings: 4,
        public: '1',
        image_url: 'https://example.com/shakshuka.jpg',
        ingredients: [
          { name: 'Heirloom Tomatoes', measurement_unit: 'pcs', price: 2, quantity: 4 },
          { name: 'Smoked Harissa', measurement_unit: 'tbsp', price: 4, quantity: 2 }
        ]
      }
    }

    post save_recipe_ai_sous_chef_path, params: payload
    saved = Recipe.find_by!(name: 'AI Spiced Shakshuka Royale')

    expect(response).to redirect_to(recipe_path(saved))
    expect(saved.public).to be(true)
    expect(saved.image_url).to eq('https://example.com/shakshuka.jpg')
    expect(saved.recipe_foods.count).to eq(2)

    get public_recipes_path
    expect(response.body).to include('AI Spiced Shakshuka Royale')
  end

  it 'returns 422 JSON when saving an invalid recipe payload' do
    post save_recipe_ai_sous_chef_path(format: :json), params: { recipe: { name: '' } }

    expect(response).to have_http_status(:unprocessable_entity)
    expect(JSON.parse(response.body)['errors']).not_to be_empty
  end
end
