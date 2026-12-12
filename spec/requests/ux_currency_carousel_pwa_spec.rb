require 'rails_helper'

RSpec.describe 'UX Polish: Currency Switcher, Hero Carousel, Uniform Photos & PWA Auto-Hide', type: :request do
  let!(:demo_user) { DemoAccountSeeder.seed_all! }

  it 'switches currency to MAD and EUR and formats prices on /foods, /recipes/:id, and /general_shopping_list' do
    sign_in demo_user
    recipe = demo_user.recipes.first

    patch currency_path, params: { currency: 'MAD' }
    expect(response).to have_http_status(:redirect)

    get foods_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include('DH')

    get recipe_path(recipe)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include('DH')

    get general_shopping_list_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include('DH')

    patch currency_path, params: { currency: 'EUR' }
    get recipe_path(recipe)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include('€')
  end

  it 'renders the hero dish carousel with slides, dots, and controls on /public_recipes' do
    get public_recipes_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include('data-controller="hero-carousel"')
    expect(response.body).to include('data-hero-carousel-target="slide"')
    expect(response.body).to include('data-hero-carousel-target="dot"')
    expect(response.body).to include('hero-carousel#next')
    expect(response.body).to include('hero-carousel#prev')
  end

  it 'enforces uniform fixed photo container dimensions on /recipes/:id' do
    recipe = demo_user.recipes.first
    get recipe_path(recipe)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include('h-[240px] sm:h-[320px] lg:h-[380px] overflow-hidden rounded-2xl')
    expect(response.body).to include('object-cover object-center')
  end

  it 'hides Install App buttons by default and hides desktop footer on mobile' do
    get public_recipes_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include('style="display: none;"')
    expect(response.body).to include('data-pwa-install-target="installBtn"')
    expect(response.body).to include('hidden lg:block mt-16')
    expect(response.body).to include('data-pwa-install-target="wakingBanner"')
  end
end
