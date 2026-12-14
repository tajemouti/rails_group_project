Rails.application.routes.draw do
  get 'up' => 'rails/health#show', as: :rails_health_check
  get '/health', to: 'health#show'
  match '/health', to: 'health#preflight', via: :options
  get '/tts', to: 'tts#show', as: :tts

  devise_for :users, controllers: { sessions: 'users/sessions', passwords: 'users/passwords' }

  root 'public_recipes#index'

  post 'demo_session', to: 'demo_sessions#create', as: :demo_session
  post 'demo_session/reset', to: 'demo_sessions#reset', as: :reset_demo_session
  post 'locale', to: 'locales#update', as: :locale
  match 'currency', to: 'currencies#update', via: %i[post patch], as: :currency

  resources :public_recipes, only: [:index] do
    collection do
      post :import_more
      get :live_search
      post :import_single
    end
  end
  resources :foods, only: %i[index new create update destroy] do
    collection do
      delete :bulk_destroy
      post :restock
    end
  end

  resources :recipes do
    member do
      patch :toggle_public
      post :cook
      get :shopping_list
    end
    resources :recipe_foods, only: %i[create update destroy]
    resource :like, only: %i[create destroy], controller: 'recipe_likes'
    resource :bookmark, only: %i[create destroy], controller: 'recipe_bookmarks'
    resources :comments, only: %i[create destroy], controller: 'recipe_comments'
  end

  resources :chefs, only: [:show] do
    resource :follow, only: %i[create destroy], controller: 'chef_follows'
  end

  resource :account, only: %i[show update]

  resource :meal_plan, only: [:show] do
    post 'entries', to: 'meal_plans#create_entry', as: :entries
    patch 'entries/:id', to: 'meal_plans#update_entry', as: :entry
    delete 'entries/:id', to: 'meal_plans#destroy_entry'
    get 'shopping_list', to: 'meal_plans#shopping_list', as: :shopping_list
  end

  get 'general_shopping_list', to: 'general_shopping_lists#index', as: :general_shopping_list
  get 'shopping_lists', to: redirect('/general_shopping_list')
  post 'ai_sous_chef', to: 'ai_sous_chef#create', as: :ai_sous_chef
  post 'ai_sous_chef/chat', to: 'ai_sous_chef#chat', as: :chat_ai_sous_chef
  post 'ai_sous_chef/generate_recipe', to: 'ai_sous_chef#generate_recipe', as: :generate_recipe_ai_sous_chef
  post 'ai_sous_chef/save_recipe', to: 'ai_sous_chef#save_recipe', as: :save_recipe_ai_sous_chef
end
