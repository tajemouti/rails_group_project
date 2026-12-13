class RecipesController < ApplicationController
  skip_before_action :authenticate_user!, only: %i[show]
  before_action :set_recipe, only: %i[show edit update destroy toggle_public cook shopping_list]

  def index
    @recipes = current_user.recipes.with_summary_stats.recent.to_a
    @pantry_matches = PantryMatcherService.new(current_user).match_all(@recipes)
    preload_social_ids(@recipes)
    sort_recipes_by_readiness!(@recipes) if params[:ready] == '1'
  end

  def show
    authorize! :read, @recipe
    @recipe_foods = @recipe.recipe_foods.includes(:food).order(created_at: :asc)
    @available_foods = current_user ? current_user.foods.alphabetical : Food.none
    @recipe_food = RecipeFood.new
    @comments = @recipe.recipe_comments.includes(:user).recent
    @new_comment = RecipeComment.new
  end

  def shopping_list
    authorize! :read, @recipe
    @multiplier = params[:servings_multiplier].to_f
    @multiplier = 1.0 unless @multiplier.positive?
    calc = RecipeShoppingListCalculator.new(
      recipe: @recipe,
      user: current_user,
      servings_multiplier: @multiplier,
      locale: I18n.locale
    )
    @items = calc.items
    @total_items_count = calc.total_items_count
    @total_cost = calc.total_cost
  end

  def new
    @recipe = current_user.recipes.new(servings: 4, cuisine: 'Mediterranean', difficulty: 'Medium', public: true)
    2.times { @recipe.recipe_foods.build(quantity: 1, measurement_unit: 'pcs', unit_price: 5) }
  end

  def create
    @recipe = current_user.recipes.new(resolved_recipe_params)
    sync_custom_cuisine_translation!(@recipe)
    if @recipe.save
      RecipeTranslationService.new(recipe: @recipe, source_locale: I18n.locale).call
      redirect_to recipe_path(@recipe), notice: t('flash.recipe_created')
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    authorize! :update, @recipe
    @recipe.recipe_foods.build(quantity: 1, measurement_unit: 'pcs', unit_price: 5) if @recipe.recipe_foods.empty?
  end

  def update
    authorize! :update, @recipe
    @recipe.assign_attributes(resolved_recipe_params)
    sync_custom_cuisine_translation!(@recipe)
    if @recipe.save
      RecipeTranslationService.new(recipe: @recipe, source_locale: I18n.locale).call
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

  def cook
    authorize! :read, @recipe
    updated_count = RecipeCookService.new(
      user: current_user,
      recipe: @recipe,
      servings_multiplier: params[:servings_multiplier]
    ).call

    respond_to do |format|
      format.json { render json: { updated_count: updated_count }, status: :ok }
      format.html do
        redirect_to recipe_path(@recipe),
                    notice: t('flash.pantry_deducted', count: updated_count),
                    status: :see_other
      end
    end
  end

  def destroy
    authorize! :destroy, @recipe
    @recipe.destroy!
    redirect_to recipes_path, notice: t('flash.recipe_deleted'), status: :see_other
  end

  private

  def preload_social_ids(recipes)
    ids = recipes.map(&:id)
    @liked_recipe_ids = current_user.recipe_likes.where(recipe_id: ids).pluck(:recipe_id).to_set
    @bookmarked_recipe_ids = current_user.recipe_bookmarks.where(recipe_id: ids).pluck(:recipe_id).to_set
  end

  def sort_recipes_by_readiness!(recipes)
    recipes.sort_by! do |recipe|
      match = @pantry_matches[recipe.id]
      has_items = match&.total_count.to_i.positive? ? 0 : 1
      [has_items, -(match&.readiness_percent || 0), match&.missing_count || 999, -(match&.matched_count || 0)]
    end
  end

  def set_recipe
    @recipe = Recipe.includes(:user).find(params[:id])
  end

  def recipe_params
    params.require(:recipe).permit(
      :name, :preparation_time, :cooking_time, :description,
      :public, :cuisine, :custom_cuisine, :difficulty, :servings, :image_key, :image_url, :steps,
      recipe_foods_attributes: %i[id ingredient_name quantity measurement_unit unit_price _destroy]
    )
  end

  def resolved_recipe_params
    attrs = recipe_params.to_h
    custom = attrs.delete('custom_cuisine').to_s.strip
    attrs['cuisine'] = custom if attrs['cuisine'] == '__custom__' && custom.present?
    attrs['cuisine'] = attrs['cuisine'].to_s.strip
    attrs
  end

  def sync_custom_cuisine_translation!(recipe)
    return if recipe.cuisine.blank?

    locale_key = I18n.locale.to_s
    current_map = recipe.translations.is_a?(Hash) ? recipe.translations.deep_dup : {}
    current_map[locale_key] ||= {}
    current_map[locale_key]['cuisine'] = recipe.cuisine
    recipe.translations = current_map
  end
end
