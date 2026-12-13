class RecipeLikesController < ApplicationController
  before_action :set_recipe

  def create
    authorize! :read, @recipe
    current_user.recipe_likes.find_or_create_by!(recipe: @recipe)
    @recipe.reload
    respond_with_like_button
  end

  def destroy
    authorize! :read, @recipe
    current_user.recipe_likes.where(recipe: @recipe).destroy_all
    @recipe.reload
    respond_with_like_button
  end

  private

  def set_recipe
    @recipe = Recipe.find(params[:recipe_id])
  end

  def respond_with_like_button
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: turbo_stream.replace(
          "recipe_like_#{@recipe.id}",
          partial: 'recipes/like_button',
          locals: { recipe: @recipe, liked: current_user.liked?(@recipe) }
        )
      end
      format.html { redirect_back fallback_location: recipe_path(@recipe) }
    end
  end
end
