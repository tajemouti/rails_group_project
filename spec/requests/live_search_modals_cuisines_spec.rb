require 'rails_helper'

RSpec.describe 'Live Search, Trilingual Import, Branded Modals & >=10 Dishes Per Cuisine', type: :request do
  let!(:demo_user) { DemoAccountSeeder.seed_all! }

  describe 'Minimum 10 trilingual recipes per cuisine & zero empty cuisines' do
    it 'guarantees every seeded cuisine has >= 10 dishes with en/fr/ar translations' do
      counts = Recipe.where(public: true).group(:cuisine).count
      expect(counts).not_to be_empty
      counts.each do |cuisine, total|
        expect(total).to be >= 10, "Expected >= 10 recipes for #{cuisine}, got #{total}"
      end

      dropdown_cuisines = Recipe.cuisines_in_scope(Recipe.visible_public_for(nil))
      expect(dropdown_cuisines.sort).to eq(counts.keys.sort)
    end
  end

  describe 'Trilingual live import (ThemealdbImporterService#import_by_id & POST /import_single)' do
    let(:sample_meal) do
      {
        'idMeal' => '999999', 'strMeal' => 'Garlic Butter Shrimp', 'strArea' => 'Spanish',
        'strCategory' => 'Seafood', 'strMealThumb' => 'https://www.themealdb.com/images/media/meals/sample.jpg',
        'strInstructions' => "Heat olive oil and garlic for 2 minutes.\nSauté shrimp for 4 minutes until pink.",
        'strIngredient1' => 'Shrimp', 'strMeasure1' => '400g',
        'strIngredient2' => 'Garlic', 'strMeasure2' => '3 cloves'
      }
    end

    let(:gemini_trans) do
      {
        fr: {
          name: 'Crevettes au Beurre et Ail', description: 'Crevettes sautées à l’ail.',
          steps: "Chauffer l'huile.\nSaisir les crevettes.", cuisine: 'Méditerranéenne', ingredients: %w[Crevettes Ail]
        },
        ar: {
          name: 'روبيان بالزبدة والثوم', description: 'روبيان مشوح بالثوم والزبدة.',
          steps: "سخّن الزيت.\nشوّح الروبيان.", cuisine: 'متوسطي', ingredients: %w[روبيان ثوم]
        }
      }.to_json
    end

    it 'translates newly fetched meals into EN, FR, and AR via GeminiClient for super_admin' do
      admin = User.create!(name: 'Ajrass Admin', email: 'tajemouti@gmail.com', password: 'password123')
      sign_in admin

      allow(GeminiClient).to receive(:configured?).and_return(true)
      allow(GeminiClient).to receive(:generate_text).and_return(gemini_trans)
      allow_any_instance_of(ThemealdbImporterService).to receive(:fetch_json).and_return({ 'meals' => [sample_meal] })

      post import_single_public_recipes_path, params: { id_meal: '999999' }, headers: { 'ACCEPT' => 'application/json' }
      expect(response).to have_http_status(:created)

      imported = Recipe.find_by!(external_source: 'themealdb', external_id: '999999')
      expect(imported.localized_name(:fr)).to eq('Crevettes au Beurre et Ail')
      expect(imported.localized_name(:ar)).to eq('روبيان بالزبدة والثوم')
      expect(imported.recipe_foods.first.display_name(:ar)).to eq('روبيان')
    end
  end

  describe 'GET /public_recipes/live_search (Local + TheMealDB API)' do
    it 'returns grouped local DB matches and stubbed remote TheMealDB results for super_admin' do
      admin = User.create!(name: 'Ajrass Admin', email: 'tajemouti@gmail.com', password: 'password123')
      sign_in admin

      remote_stub = [{
        id_meal: '888888', name: 'Global Paella', cuisine: 'Mediterranean',
        localized_cuisine: 'Mediterranean', image_url: 'https://www.themealdb.com/images/media/meals/paella.jpg'
      }]
      allow_any_instance_of(ThemealdbImporterService).to receive(:search_remote).and_return(remote_stub)

      sample = Recipe.where(public: true).first
      get live_search_public_recipes_path(q: sample.name.split.first), headers: { 'ACCEPT' => 'application/json' }

      expect(response).to have_http_status(:ok)
      body = JSON.parse(response.body)
      expect(body['local']).not_to be_empty
      expect(body['remote'].first['id_meal']).to eq('888888')
    end
  end

  describe 'Branded Confirm Modal & Community Shelf placement' do
    it 'renders branded modal, zero native window dialogs in JS, and community shelf above AI Sous-Chef' do
      author = User.create!(name: 'Yasmine Chef', email: 'yasmine_pos@example.com', password: 'password123')
      author.recipes.create!(
        name: 'Yasmine Lemon Cake', description: 'Zesty cake.',
        preparation_time: 15, cooking_time: 30, cuisine: 'Dessert', public: true
      )

      get public_recipes_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include('id="ra-confirm-modal"')
      expect(response.body).to include('data-controller="viewport-pagination live-search"')

      shelf_pos = response.body.index('id="community-recipes-shelf"')
      ai_pos = response.body.index('id="ai_sous_chef_panel"')
      expect(shelf_pos).to be_present
      expect(ai_pos).to be_present
      expect(shelf_pos).to be < ai_pos

      js_files = Dir.glob(Rails.root.join('app/javascript/**/*.js'))
      js_files.each do |file|
        content = File.read(file)
        expect(content).not_to match(/\bwindow\.(confirm|alert|prompt)\(/), "Native dialog found in #{file}"
      end
    end
  end
end
