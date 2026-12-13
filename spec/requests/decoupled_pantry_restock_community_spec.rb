require 'rails_helper'

RSpec.describe 'Decoupled Ingredients, Restock Lifecycle, Community Shelf & Arabic Units', type: :request do
  let!(:demo_user) { DemoAccountSeeder.seed_all! }

  describe 'Decoupled recipe ingredients from Pantry deletion' do
    it 'preserves recipe ingredients and cost when foods are deleted (single & bulk)' do
      user = User.create!(name: 'Nadia Chef', email: 'nadia_decouple@example.com', password: 'password123')
      food1 = user.foods.create!(food: 'Olive Oil', measurement_unit: 'tbsp', price: 4, quantity: 3)
      food2 = user.foods.create!(food: 'Fresh Mint', measurement_unit: 'bunch', price: 3, quantity: 2)
      recipe = user.recipes.create!(
        name: 'Herb Salad', description: 'Crisp salad.', preparation_time: 10, cooking_time: 0, public: true
      )
      recipe.recipe_foods.create!(food: food1, quantity: 2)
      recipe.recipe_foods.create!(food: food2, quantity: 1)

      sign_in user
      delete food_path(food1)
      delete bulk_destroy_foods_path, params: { food_ids: [food2.id] }

      expect(user.foods.count).to eq(0)
      expect(recipe.reload.recipe_foods.count).to eq(2)
      expect(recipe.total_price).to eq(11)

      get recipe_path(recipe)
      expect(response).to have_http_status(:ok)
      expect(response.body).to include('Olive Oil')
      expect(response.body).to include('Fresh Mint')
    end
  end

  describe 'Dynamic recipe form with nested ingredients & auto-translation' do
    it 'creates a recipe with nested ingredients, auto-translates EN/FR/AR, and omits Preset Gallery' do
      user = User.create!(name: 'Ajrass Chef', email: 'ajrass_form@example.com', password: 'password123')
      sign_in user

      get new_recipe_path
      expect(response).to have_http_status(:ok)
      expect(response.body).not_to include('tab_gallery')
      expect(response.body).to include('recipe-ingredients-form')

      post recipes_path, params: {
        recipe: {
          name: 'Spiced Chickpea Bowl',
          cuisine: 'Moroccan',
          difficulty: 'Easy',
          preparation_time: 10,
          cooking_time: 20,
          servings: 4,
          description: 'Hearty spiced chickpeas.',
          steps: 'Simmer for 15 minutes.',
          public: true,
          recipe_foods_attributes: {
            '0' => { ingredient_name: 'Chickpeas', quantity: 2, measurement_unit: 'cups', unit_price: 6 }
          }
        }
      }

      created = user.recipes.reload.order(:id).last
      expect(created.recipe_foods.count).to eq(1)
      expect(created.translations.keys).to include('en', 'fr', 'ar')
      expect(created.recipe_foods.first.display_unit(:ar)).to eq('كوب')
    end
  end

  describe 'Recipe Shopping List -> Restock Pantry -> Inline Pantry Editor -> Cook Deduction' do
    it 'generates single-recipe shopping list, restocks pantry, edits inline, and deducts on cook' do
      user = User.create!(name: 'Karim Cook', email: 'karim_cycle@example.com', password: 'password123')
      recipe = demo_user.recipes.includes(:recipe_foods).first
      first_rf = recipe.recipe_foods.first

      sign_in user
      get shopping_list_recipe_path(recipe, servings_multiplier: 1.5)
      expect(response).to have_http_status(:ok)
      expect(response.body).to include('data-shopping-checklist-target="missingCount"')
      expect(response.body).to include('restockPantry')

      post restock_foods_path,
           params: {
             items: [{
               name: first_rf.base_name,
               quantity: 5,
               measurement_unit: first_rf.base_unit,
               unit_price: first_rf.effective_unit_price
             }]
           },
           headers: { 'ACCEPT' => 'application/json' }
      expect(response).to have_http_status(:ok)

      restocked = user.foods.find_by('LOWER(food) = ?', first_rf.base_name.downcase)
      expect(restocked).to be_present
      expect(restocked.quantity).to eq(5)

      # Inline pantry price & quantity update
      patch food_path(restocked),
            params: { food: { price: 15, quantity: 7 } },
            headers: { 'ACCEPT' => 'text/vnd.turbo-stream.html' }
      expect(response).to have_http_status(:ok)
      expect(restocked.reload.price).to eq(15)
      expect(restocked.quantity).to eq(7)

      # Cook deduction
      post cook_recipe_path(recipe), params: { servings_multiplier: '1.0' }
      expect(restocked.reload.quantity).to be < 7
    end
  end

  describe 'Community Shared Recipes shelf, personalized AI greeting & Arabic translations' do
    it 'renders Community Shared Recipes shelf, hides fake chefs on catalog cards, and translates units/cuisines' do
      author = User.create!(name: 'Salma Benali', email: 'salma@example.com', password: 'password123')
      author.recipes.create!(
        name: 'Salma Homemade Pastilla',
        description: 'Crispy layered pie.',
        preparation_time: 30,
        cooking_time: 40,
        servings: 6,
        cuisine: 'Moroccan',
        difficulty: 'Chef',
        public: true
      )

      sign_in author
      get public_recipes_path(locale: 'ar')
      expect(response).to have_http_status(:ok)
      expect(response.body).to include('وصفات شاركها الطهاة')
      expect(response.body).to include('Salma Homemade Pastilla')
      expect(response.body).to include('Salma Benali')
      expect(response.body).to include('مرحباً Salma!')
      expect(I18n.t('cuisines.Chinese', locale: :ar)).to eq('صيني')
      expect(I18n.t('cuisines.Thai', locale: :ar)).to eq('تايلاندي')
      expect(Food.translate_unit('tbsp', :ar)).to eq('ملعقة كبيرة')
      expect(Food.translate_unit('cloves', :ar)).to eq('فص')
    end
  end
end
