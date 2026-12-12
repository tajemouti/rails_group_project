class MealPlansController < ApplicationController
  def show
    load_board_data
  end

  def create_entry
    recipe = accessible_recipe(entry_params[:recipe_id])
    return redirect_to(meal_plan_path, alert: t('flash.unauthorized')) unless recipe

    @entry = current_user.meal_plan_entries.new(entry_params.merge(recipe: recipe))
    if @entry.save
      redirect_to meal_plan_path, notice: t('flash.meal_plan_added'), status: :see_other
    else
      redirect_to meal_plan_path, alert: @entry.errors.full_messages.to_sentence
    end
  end

  def update_entry
    @entry = current_user.meal_plan_entries.find(params[:id])
    if @entry.update(entry_params.slice(:servings_multiplier, :day_of_week, :meal_slot))
      redirect_to meal_plan_path, notice: t('flash.meal_plan_updated'), status: :see_other
    else
      redirect_to meal_plan_path, alert: @entry.errors.full_messages.to_sentence
    end
  end

  def destroy_entry
    @entry = current_user.meal_plan_entries.find(params[:id])
    @entry.destroy!

    respond_to do |format|
      format.turbo_stream { render turbo_stream: turbo_stream.remove("meal_entry_#{@entry.id}") }
      format.html { redirect_to meal_plan_path, notice: t('flash.meal_plan_removed'), status: :see_other }
    end
  end

  def shopping_list
    @calculator = WeeklyShoppingListCalculator.new(current_user)
    @items = @calculator.items
    @total_items_count = @calculator.total_items_count
    @total_cost = @calculator.total_cost
    @planned_count = current_user.meal_plan_entries.count
  end

  private

  def load_board_data
    @entries_by_day = current_user.meal_plan_entries.includes(:recipe).ordered.group_by(&:day_of_week)
    @available_recipes = Recipe.where(public: true).or(Recipe.where(user_id: current_user.id)).recent
    @planned_count = current_user.meal_plan_entries.count
  end

  def accessible_recipe(recipe_id)
    recipe = Recipe.find_by(id: recipe_id)
    return nil unless recipe && can?(:read, recipe)

    recipe
  end

  def entry_params
    params.require(:meal_plan_entry).permit(:recipe_id, :day_of_week, :meal_slot, :servings_multiplier)
  end
end
