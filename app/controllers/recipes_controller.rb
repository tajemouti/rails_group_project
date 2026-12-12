class RecipesController < ApplicationController
  skip_before_action :authenticate_user!, only: [:show]
  before_action :set_recipe, only: %i[show edit update destroy toggle_public]

  def index
    @recipes = current_user.recipes.with_summary_stats.recent
  end

  def show
    authorize! :read, @recipe
    @recipe_foods = @recipe.recipe_foods.includes(:food).order(created_at: :asc)
    @available_foods = current_user ? current_user.foods.alphabetical : Food.none
    @recipe_food = RecipeFood.new
  end

  def new
    @recipe = current_user.recipes.new(servings: 4, cuisine: 'Mediterranean', difficulty: 'Medium', public: true)
  end

  def create
    @recipe = current_user.recipes.new(recipe_params)
    if @recipe.save
      redirect_to recipe_path(@recipe), notice: t('flash.recipe_created')
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    authorize! :update, @recipe
  end

  def update
    authorize! :update, @recipe
    if @recipe.update(recipe_params)
      redirect_to recipe_path(@recipe), notice: t('flash.recipe_updated')
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def toggle_public
    authorize! :update, @recipe
    @recipe.update!(public: !@recipe.public)

    respond_to do |format|
      format.turbo_stream
      format.html { redirect_to recipe_path(@recipe), notice: t('flash.visibility_updated') }
    end
  end

  def destroy
    authorize! :destroy, @recipe
    @recipe.destroy!
    redirect_to recipes_path, notice: t('flash.recipe_deleted'), status: :see_other
  end

  private

  def set_recipe
    @recipe = Recipe.includes(:user).find(params[:id])
  end

  def recipe_params
    params.require(:recipe).permit(
      :name, :preparation_time, :cooking_time, :description,
      :public, :cuisine, :difficulty, :servings, :image_key, :image_url, :steps
    )
  end
end
