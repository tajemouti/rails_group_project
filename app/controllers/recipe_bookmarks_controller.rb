class RecipeBookmarksController < ApplicationController
  before_action :set_recipe

  def create
    authorize! :read, @recipe
    current_user.recipe_bookmarks.find_or_create_by!(recipe: @recipe)
    respond_with_bookmark_button
  end

  def destroy
    authorize! :read, @recipe
    current_user.recipe_bookmarks.where(recipe: @recipe).destroy_all
    respond_with_bookmark_button
  end

  private

  def set_recipe
    @recipe = Recipe.find(params[:recipe_id])
  end

  def respond_with_bookmark_button
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: turbo_stream.replace(
          "recipe_bookmark_#{@recipe.id}",
          partial: 'recipes/bookmark_button',
          locals: { recipe: @recipe, bookmarked: current_user.bookmarked?(@recipe) }
        )
      end
      format.html { redirect_back fallback_location: recipe_path(@recipe) }
    end
  end
end
