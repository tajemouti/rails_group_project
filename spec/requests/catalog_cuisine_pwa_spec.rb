require 'rails_helper'

RSpec.describe '50+ Trilingual Catalog, Custom Cuisines & PWA Install', type: :request do
  let(:user) { User.create!(name: 'Chef World', email: 'worldchef@example.com', password: 'password123') }

  it 'seeds 50+ unique trilingual public recipes with ingredients and distinct images' do
    DemoAccountSeeder.seed_all!

    public_recipes = Recipe.where(public: true).includes(:recipe_foods)
    expect(public_recipes.count).to be >= 50
    expect(public_recipes.map(&:image_path).uniq.count).to eq(public_recipes.count)

    public_recipes.each do |recipe|
      expect(recipe.recipe_foods).not_to be_empty
      expect(recipe.translations.dig('fr', 'name')).to be_present
      expect(recipe.translations.dig('ar', 'name')).to be_present
    end
  end

  it 'creates a recipe with a custom cuisine and includes it in dynamic Discover filters' do
    sign_in user

    post recipes_path, params: {
      recipe: {
        name: 'Peruvian Classic Ceviche',
        cuisine: '__custom__',
        custom_cuisine: 'Peruvian',
        difficulty: 'Easy',
        preparation_time: 20,
        cooking_time: 0,
        servings: 4,
        description: 'Fresh lime-cured coastal ceviche.',
        steps: 'Marinate fish in lime juice for 15 min.',
        public: true
      }
    }

    created = Recipe.find_by!(name: 'Peruvian Classic Ceviche')
    expect(created.cuisine).to eq('Peruvian')
    expect(Recipe.available_cuisines).to include('Peruvian')

    get public_recipes_path(cuisine: 'Peruvian')
    expect(response).to have_http_status(:ok)
    expect(response.body).to include('Peruvian Classic Ceviche')
    expect(response.body).to include('window.__pwaDeferredPrompt')
  end
end
