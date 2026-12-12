Rails.application.routes.draw do
  get 'up' => 'rails/health#show', as: :rails_health_check
  get '/health', to: 'health#show'
  match '/health', to: 'health#preflight', via: :options

  devise_for :users

  root 'public_recipes#index'

  post 'demo_session', to: 'demo_sessions#create', as: :demo_session
  post 'locale', to: 'locales#update', as: :locale

  resources :public_recipes, only: [:index]
  resources :foods, only: %i[index new create update destroy]

  resources :recipes do
    member do
      patch :toggle_public
    end
    resources :recipe_foods, only: %i[create update destroy]
  end

  get 'general_shopping_list', to: 'general_shopping_lists#index', as: :general_shopping_list
  get 'shopping_lists', to: redirect('/general_shopping_list')
  post 'ai_sous_chef', to: 'ai_sous_chef#create', as: :ai_sous_chef
end
