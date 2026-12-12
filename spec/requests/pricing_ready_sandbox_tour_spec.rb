require 'rails_helper'

RSpec.describe 'MAD Pricing, Ready Filter, Ephemeral Demo Sandbox, Tour & PWA Splash', type: :request do
  let!(:demo_user) { DemoAccountSeeder.seed_all! }

  describe 'Moroccan Dirham (MAD) default currency & realistic market pricing' do
    it 'calibrates ingredients to realistic Moroccan market prices in MAD' do
      expect(MoroccanPriceCalibrator.calibrate(name: 'Garlic', unit: 'cloves')).to eq(1)
      expect(MoroccanPriceCalibrator.calibrate(name: 'Fresh Basil', unit: 'bunch')).to eq(3)
      expect(MoroccanPriceCalibrator.calibrate(name: 'Chicken Breast', unit: 'kg')).to eq(45)
      expect(MoroccanPriceCalibrator.calibrate(name: 'Extra Virgin Olive Oil', unit: 'l')).to eq(85)
    end

    it 'defaults to MAD (DH) and converts cleanly to USD and EUR' do
      sign_in demo_user
      recipe = demo_user.recipes.first

      get recipe_path(recipe)
      expect(response).to have_http_status(:ok)
      expect(response.body).to include('DH')

      patch currency_path, params: { currency: 'USD' }
      get recipe_path(recipe)
      expect(response.body).to include('$')

      patch currency_path, params: { currency: 'EUR' }
      get recipe_path(recipe)
      expect(response.body).to include('€')
    end
  end

  describe 'What Can I Cook Now? (?ready=1) sorting before pagination' do
    it 'ranks 100% ready dishes onto page 1 even when older than other pages' do
      cook_user = User.create!(name: 'Cook Tester', email: 'cook@example.com', password: 'password123')
      ready_food = cook_user.foods.create!(
        food: 'Unique Golden Saffron', measurement_unit: 'tsp', price: 12, quantity: 5
      )
      ready_recipe = cook_user.recipes.create!(
        name: 'Aaa Ready Saffron Dish',
        description: 'Ready to cook right now.',
        preparation_time: 10,
        cooking_time: 15,
        servings: 2,
        cuisine: 'Moroccan',
        difficulty: 'Easy',
        public: true,
        updated_at: 2.years.ago
      )
      ready_recipe.recipe_foods.create!(food: ready_food, quantity: 1)

      sign_in cook_user
      get public_recipes_path(ready: '1')

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('Aaa Ready Saffron Dish')
    end
  end

  describe 'Ephemeral auto-resetting Demo Sandbox' do
    it 'isolates sandbox recipes from guests and destroys sandbox on sign-out' do
      post demo_session_path
      expect(response).to have_http_status(:redirect)

      sandbox_user = User.where(demo_sandbox: true).order(created_at: :desc).first
      expect(sandbox_user).to be_present

      sandbox_user.recipes.create!(
        name: 'Private Sandbox Tajine Secret',
        description: 'Only visible to this sandbox session.',
        preparation_time: 10,
        cooking_time: 20,
        servings: 2,
        cuisine: 'Moroccan',
        difficulty: 'Easy',
        public: true
      )

      get public_recipes_path
      expect(response.body).to include('Private Sandbox Tajine Secret')

      # Sign out destroys the ephemeral sandbox user and all their records
      delete destroy_user_session_path
      expect(User.exists?(sandbox_user.id)).to be(false)
      expect(Recipe.exists?(name: 'Private Sandbox Tajine Secret')).to be(false)

      get public_recipes_path
      expect(response.body).not_to include('Private Sandbox Tajine Secret')
    end

    it 'purges expired demo sandbox accounts automatically' do
      expired = User.create!(
        name: 'Expired Demo',
        email: 'expired_demo@sandbox.recipe-atelier.local',
        password: 'password123',
        demo_sandbox: true,
        demo_expires_at: 10.minutes.ago
      )

      DemoSandboxCleaner.purge_expired!
      expect(User.exists?(expired.id)).to be(false)
    end
  end

  describe 'Guided Tour, Locked Mobile Hero Carousel & PWA Launch Splash' do
    it 'renders guided tour, locked hero viewport, and standalone-only splash screen' do
      get public_recipes_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include('guided-tour')
      expect(response.body).to include('data-guided-tour-target="welcomePill"')
      expect(response.body).to include('id="ra-pwa-splash"')
      expect(response.body).to include('apple-mobile-web-app-capable')
      expect(response.body).to include('h-[220px] sm:h-[260px] lg:h-[300px]')
    end
  end
end
