class RecipeFoodsController < ApplicationController
  before_action :set_recipe
  before_action :authorize_recipe_owner!

  def create
    @recipe_food = @recipe.recipe_foods.find_or_initialize_by(food_id: recipe_food_params[:food_id])
    added_qty = recipe_food_params[:quantity].to_i
    @recipe_food.quantity = @recipe_food.persisted? ? @recipe_food.quantity + added_qty : added_qty

    if @recipe_food.save
      load_recipe_ingredients
      respond_to do |format|
        format.turbo_stream
        format.html { redirect_to recipe_path(@recipe), notice: t('flash.ingredient_added') }
      end
    else
      redirect_to recipe_path(@recipe), alert: @recipe_food.errors.full_messages.to_sentence
    end
  end

  def update
    @recipe_food = @recipe.recipe_foods.find(params[:id])
    if @recipe_food.update(quantity: recipe_food_params[:quantity])
      load_recipe_ingredients
      respond_to do |format|
        format.turbo_stream
        format.html { redirect_to recipe_path(@recipe), notice: t('flash.ingredient_updated') }
      end
    else
      redirect_to recipe_path(@recipe), alert: @recipe_food.errors.full_messages.to_sentence
    end
  end

  def destroy
    @recipe_food = @recipe.recipe_foods.find(params[:id])
    @recipe_food.destroy!
    load_recipe_ingredients

    respond_to do |format|
      format.turbo_stream
      format.html { redirect_to recipe_path(@recipe), notice: t('flash.ingredient_removed'), status: :see_other }
    end
  end

  private

  def set_recipe
    @recipe = Recipe.find(params[:recipe_id])
  end

  def authorize_recipe_owner!
    authorize! :update, @recipe
  end

  def load_recipe_ingredients
    @recipe_foods = @recipe.recipe_foods.includes(:food).order(created_at: :asc)
    @available_foods = current_user.foods.alphabetical
  end

  def recipe_food_params
    params.require(:recipe_food).permit(:food_id, :quantity)
  end
end
