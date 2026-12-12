require 'rails_helper'

RSpec.describe 'Weekly Meal Planner & Unified Shopping List', type: :request do
  let(:user) { User.create!(name: 'Chef Plan', email: 'planner@example.com', password: 'password123') }
  let!(:rice) { user.foods.create!(food: 'Arborio Rice', measurement_unit: 'cups', price: 3, quantity: 1) }
  let!(:recipe) do
    r = user.recipes.create!(
      name: 'Porcini Risotto', preparation_time: 15, cooking_time: 30, description: 'Creamy risotto.', public: true
    )
    r.recipe_foods.create!(food: rice, quantity: 2)
    r
  end

  before { sign_in user }

  it 'creates, lists, aggregates into weekly shopping list, and removes meal plan entries' do
    post entries_meal_plan_path, params: {
      meal_plan_entry: { recipe_id: recipe.id, day_of_week: 0, meal_slot: 'dinner', servings_multiplier: 1.5 }
    }
    expect(response).to redirect_to(meal_plan_path)
    entry = user.meal_plan_entries.last
    expect(entry).to be_present

    get meal_plan_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include('Porcini Risotto')

    # Needed: ceil(2 * 1.5) = 3 cups, in pantry = 1 => missing 2 cups * $3 = $6
    get shopping_list_meal_plan_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include('Arborio Rice')
    expect(response.body).to include('6 DH')

    delete entry_meal_plan_path(entry)
    expect(response).to redirect_to(meal_plan_path)
    expect(MealPlanEntry.exists?(entry.id)).to be(false)
  end
end
