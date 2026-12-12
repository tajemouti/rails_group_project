require 'rails_helper'

RSpec.describe 'Recipe Custom Image Upload & URL', type: :request do
  let(:user) { User.create!(name: 'Chef Photo', email: 'customphoto@example.com', password: 'password123') }

  before { sign_in user }

  it 'saves and renders a custom uploaded base64 Data URI on recipe creation' do
    data_uri = 'data:image/jpeg;base64,/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAAgGBgcGBQgHBwcJCQgKDBQNDAsLDBkSEw8UHRof'
    post recipes_path, params: {
      recipe: {
        name: 'Homemade Olive Focaccia',
        cuisine: 'Italian',
        difficulty: 'Easy',
        preparation_time: 15,
        cooking_time: 25,
        servings: 4,
        description: 'Crisp homemade bread.',
        steps: 'Bake until golden.',
        image_url: data_uri,
        public: true
      }
    }

    recipe = Recipe.find_by!(name: 'Homemade Olive Focaccia')
    expect(response).to redirect_to(recipe_path(recipe))
    expect(recipe.image_url).to eq(data_uri)

    get recipe_path(recipe)
    expect(response.body).to include(data_uri)
  end
end
