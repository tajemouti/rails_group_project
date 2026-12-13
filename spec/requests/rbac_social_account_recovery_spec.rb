require 'rails_helper'

RSpec.describe 'Strict RBAC, Guest Gating, Social Network, Account Studio & Password Recovery', type: :request do
  let!(:super_admin) { User.create!(name: 'Ajrass Admin', email: 'tajemouti@gmail.com', password: 'password123') }
  let!(:chef_a) { User.create!(name: 'Chef Amina', email: 'amina@example.com', password: 'password123') }
  let!(:chef_b) { User.create!(name: 'Chef Karim', email: 'karim@example.com', password: 'password123') }
  let!(:public_recipe) do
    chef_a.recipes.create!(
      name: 'Saffron Chicken Tagine',
      description: 'Slow-braised Moroccan tagine with preserved lemon.',
      preparation_time: 20,
      cooking_time: 50,
      servings: 4,
      cuisine: 'Moroccan',
      difficulty: 'Medium',
      public: true,
      steps: "1. Marinate chicken.\n2. Simmer for 45 minutes."
    )
  end

  describe 'Strict RBAC & Super Admin' do
    it 'automatically assigns super_admin role to tajemouti@gmail.com' do
      expect(super_admin.reload.role).to eq('super_admin')
      expect(super_admin.super_admin?).to be(true)
      expect(chef_a.super_admin?).to be(false)
    end

    it 'blocks standard users and guests from global TheMealDB imports' do
      post import_more_public_recipes_path
      expect(response).to redirect_to(public_recipes_path)

      sign_in chef_a
      post import_single_public_recipes_path, params: { id_meal: '12345' }, headers: { 'ACCEPT' => 'application/json' }
      expect(response).to have_http_status(:forbidden)

      get public_recipes_path
      expect(response.body).not_to include(import_more_public_recipes_path)
    end

    it 'blocks standard users from editing or deleting other recipes, while allowing super_admin' do
      sign_in chef_b
      get edit_recipe_path(public_recipe)
      expect(response).to redirect_to(root_path)

      delete recipe_path(public_recipe)
      expect(response).to redirect_to(root_path)
      expect(Recipe.exists?(public_recipe.id)).to be(true)

      sign_out chef_b
      sign_in super_admin
      get edit_recipe_path(public_recipe)
      expect(response).to have_http_status(:ok)
    end
  end

  describe 'Guest Action Gating & Branded Auth Gate Modal' do
    it 'allows public browsing but gates shopping_list, cook, save_recipe, and account' do
      get recipe_path(public_recipe)
      expect(response).to have_http_status(:ok)
      expect(response.body).to include('id="ra-auth-gate-modal"')

      get shopping_list_recipe_path(public_recipe)
      expect(response).to redirect_to(new_user_session_path)

      post cook_recipe_path(public_recipe)
      expect(response).to redirect_to(new_user_session_path)

      post save_recipe_ai_sous_chef_path, params: { recipe: { name: 'Hack' } }
      expect(response).to redirect_to(new_user_session_path)

      get account_path
      expect(response).to redirect_to(new_user_session_path)
    end
  end

  describe 'Culinary Social Network (Likes, Bookmarks, Comments, Follows)' do
    it 'supports Turbo Stream likes, bookmarks, comments with Made It badge, and chef follows' do
      sign_in chef_b

      # Like & counter cache
      post recipe_like_path(public_recipe), headers: { 'ACCEPT' => 'text/vnd.turbo-stream.html' }
      expect(response).to have_http_status(:ok)
      expect(public_recipe.reload.likes_count).to eq(1)

      delete recipe_like_path(public_recipe), headers: { 'ACCEPT' => 'text/vnd.turbo-stream.html' }
      expect(public_recipe.reload.likes_count).to eq(0)

      # Bookmark
      post recipe_bookmark_path(public_recipe), headers: { 'ACCEPT' => 'text/vnd.turbo-stream.html' }
      expect(chef_b.bookmarked?(public_recipe)).to be(true)

      # Comment with made_it
      post recipe_comments_path(public_recipe),
           params: { recipe_comment: { body: 'Turned out incredible with olives!', made_it: true } },
           headers: { 'ACCEPT' => 'text/vnd.turbo-stream.html' }
      expect(response).to have_http_status(:ok)
      expect(public_recipe.reload.comments_count).to eq(1)
      expect(response.body).to include('Turned out incredible with olives!')

      # Follow Chef A & filter discover by followed chefs
      post chef_follow_path(chef_a), headers: { 'ACCEPT' => 'text/vnd.turbo-stream.html' }
      expect(chef_b.following?(chef_a)).to be(true)

      get public_recipes_path(following: '1')
      expect(response).to have_http_status(:ok)
      expect(response.body).to include('Saffron Chicken Tagine')
    end
  end

  describe 'Chef Account Studio (/account) & Public Chef Profile (/chefs/:id)' do
    it 'updates chef profile fields and renders public profile + admin console strictly for super_admin' do
      sign_in chef_a
      patch account_path, params: {
        user: { bio: 'Passionate about slow-cooked dishes.', culinary_specialty: 'Moroccan', location: 'Rabat' }
      }
      expect(response).to redirect_to(account_path(tab: 'profile'))
      expect(chef_a.reload.location).to eq('Rabat')

      get account_path(tab: 'admin')
      expect(response).to have_http_status(:ok)
      expect(response.body).not_to include('Super Admin Console')

      sign_out chef_a
      get chef_path(chef_a)
      expect(response).to have_http_status(:ok)
      expect(response.body).to include('Passionate about slow-cooked dishes.')
      expect(response.body).to include('Saffron Chicken Tagine')

      sign_in super_admin
      get account_path(tab: 'admin')
      expect(response).to have_http_status(:ok)
      expect(response.body).to include('Super Admin Console')
    end
  end

  describe 'Devise Password Recovery' do
    it 'renders the password recovery form and sends branded reset instructions email' do
      get new_user_password_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include('Reset Your Password')

      expect do
        post user_password_path, params: { user: { email: chef_a.email } }
      end.to change { ActionMailer::Base.deliveries.size }.by(1)

      mail = ActionMailer::Base.deliveries.last
      expect(mail.to).to include(chef_a.email)
      expect(mail.body.encoded).to include('Recipe Atelier')
    end
  end
end
