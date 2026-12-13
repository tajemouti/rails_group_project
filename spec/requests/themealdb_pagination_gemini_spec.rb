require 'rails_helper'

RSpec.describe 'TheMealDB Catalog, Live Import, 6/4 Responsive Pagination & Gemini 3.5 Flash-Lite', type: :request do
  let!(:demo_user) { DemoAccountSeeder.seed_all! }

  describe 'Gemini 3.5 Flash-Lite default model' do
    it 'defaults to gemini-3.5-flash-lite without requiring new env vars' do
      allow(ENV).to receive(:fetch).and_call_original
      allow(ENV).to receive(:fetch).with('GEMINI_MODEL', 'gemini-3.5-flash-lite').and_return('gemini-3.5-flash-lite')
      expect(GeminiClient.model).to eq('gemini-3.5-flash-lite')
      expect(GeminiClient.endpoint).to include('models/gemini-3.5-flash-lite:generateContent')
    end
  end

  describe 'Seeded TheMealDB catalog & legacy purge' do
    it 'seeds 102 real trilingual TheMealDB public recipes (>=10 per cuisine) and purges legacy seeded recipes' do
      public_recipes = Recipe.where(public: true)
      expect(public_recipes.count).to eq(102)
      expect(public_recipes.where(external_source: 'themealdb').count).to eq(102)
      expect(public_recipes.where(external_source: nil).count).to eq(0)

      sample = public_recipes.first
      expect(sample.image_url).to start_with('https://www.themealdb.com/')
      expect(sample.translations.dig('fr', 'name')).to be_present
      expect(sample.translations.dig('ar', 'name')).to match(/\p{Arabic}/)
      expect(sample.recipe_foods.count).to be >= 2
    end
  end

  describe 'POST /public_recipes/import_more & ThemealdbImporterService' do
    it 'imports new recipes via ThemealdbImporterService when signed in as super_admin' do
      admin = User.create!(name: 'Ajrass Admin', email: 'tajemouti@gmail.com', password: 'password123')
      sign_in admin

      fake_recipe = demo_user.recipes.first
      importer = instance_double(ThemealdbImporterService, call: [fake_recipe])
      allow(ThemealdbImporterService).to receive(:new).and_return(importer)

      post import_more_public_recipes_path
      expect(response).to redirect_to(public_recipes_path)
      follow_redirect!
      expect(response.body).to include('Imported 1')
    end
  end

  describe 'Strict responsive pagination (6 desktop / 4 mobile)' do
    it 'renders 6 recipe cards on desktop and 4 recipe cards on mobile' do
      get public_recipes_path(per_page: 6)
      expect(response).to have_http_status(:ok)
      expect(response.body.scan('<article class="group flex flex-col').size).to eq(6)

      get public_recipes_path(per_page: 4)
      expect(response).to have_http_status(:ok)
      expect(response.body.scan('<article class="group flex flex-col').size).to eq(4)

      iphone_ua = 'Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X)'
      get public_recipes_path, headers: { 'HTTP_USER_AGENT' => iphone_ua }
      expect(response).to have_http_status(:ok)
      expect(response.body.scan('<article class="group flex flex-col').size).to eq(4)
    end
  end
end
