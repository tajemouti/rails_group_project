require 'rails_helper'

RSpec.describe 'Trilingual & Arabic RTL Localization', type: :request do
  let!(:demo_user) { DemoAccountSeeder.seed_all! }

  it 'renders Arabic RTL layout, localized footer, and Arabic seeded recipes on /public_recipes' do
    get public_recipes_path(locale: 'ar')

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('lang="ar"')
    expect(response.body).to include('dir="rtl"')
    expect(response.body).to include('Recipe Atelier')
    expect(response.body).to include('أجرس التجمعتي')
    featured_ar_title = Recipe.public_only.recent.first.localized_name(:ar)
    expect(featured_ar_title).to match(/\p{Arabic}/)
    expect(response.body).to include(featured_ar_title)
  end

  it 'serves /up health check with 200 OK' do
    get rails_health_check_path
    expect(response).to have_http_status(:ok)
  end

  it 'renders Arabic recipe steps, ingredients, and units on /recipes/:id' do
    recipe = demo_user.recipes.includes(recipe_foods: :food).first
    get recipe_path(recipe, locale: 'ar')

    expect(response).to have_http_status(:ok)
    expect(response.body).to include(recipe.localized_name(:ar))
    expect(response.body).to include(recipe.step_list(:ar).first)
    expect(response.body).to include(recipe.recipe_foods.first.food.localized_name(:ar))
  end

  it 'renders Arabic food names and units on /foods and /general_shopping_list' do
    sign_in demo_user

    get foods_path(locale: 'ar')
    expect(response).to have_http_status(:ok)
    expect(response.body).to include('زيت زيتون بكر ممتاز')
    expect(response.body).to include('ملعقة كبيرة')

    missing_item = ShoppingListCalculator.new(demo_user, locale: :ar).items.first
    expect(missing_item).to be_present

    get general_shopping_list_path(locale: 'ar')
    expect(response).to have_http_status(:ok)
    expect(response.body).to include(missing_item.name)

    get general_shopping_list_path(locale: 'ar', format: :csv)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include(missing_item.name)
  end

  it 'supports searching recipes and foods in Arabic and French' do
    sample = Recipe.public_only.first
    ar_word = sample.localized_name(:ar).split.first
    fr_word = sample.localized_name(:fr).split.first

    get public_recipes_path(locale: 'ar', q: ar_word)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include(sample.localized_name(:ar))

    get public_recipes_path(locale: 'fr', q: fr_word)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include(sample.localized_name(:fr))
  end

  it 'falls back cleanly to base attributes for custom user records without translations' do
    custom_food = demo_user.foods.create!(food: 'Custom Sumac', measurement_unit: 'tsp', price: 3, quantity: 2)
    custom_recipe = demo_user.recipes.create!(
      name: 'Custom Family Stew',
      preparation_time: 10,
      cooking_time: 20,
      description: 'Warm homemade stew.',
      steps: 'Simmer gently.',
      public: true
    )

    expect(custom_food.localized_name(:ar)).to eq('Custom Sumac')
    expect(custom_food.localized_measurement_unit(:ar)).to eq('ملعقة صغيرة')
    expect(custom_recipe.localized_name(:ar)).to eq('Custom Family Stew')
    expect(custom_recipe.localized_description(:fr)).to eq('Warm homemade stew.')
    expect(custom_recipe.localized_steps(:ar)).to eq('Simmer gently.')
  end

  it 'renders English LTR layout for ?locale=en' do
    get root_path(locale: 'en')

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('lang="en"')
    expect(response.body).to include('dir="ltr"')
    expect(response.body).to include('Designed &amp; Built by Ajrass Tajemouti')
  end
end
