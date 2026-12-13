class RecipeCommentsController < ApplicationController
  before_action :set_recipe

  def create
    authorize! :read, @recipe
    @comment = @recipe.recipe_comments.new(comment_params.merge(user: current_user))

    if @comment.save
      @recipe.reload
      @comments = @recipe.recipe_comments.includes(:user).recent
      @new_comment = RecipeComment.new
      respond_with_comments(status: :ok)
    else
      @comments = @recipe.recipe_comments.includes(:user).recent
      @new_comment = @comment
      respond_with_comments(status: :unprocessable_entity)
    end
  end

  def destroy
    @comment = @recipe.recipe_comments.find(params[:id])
    authorize! :destroy, @comment
    @comment.destroy!
    @recipe.reload
    @comments = @recipe.recipe_comments.includes(:user).recent
    @new_comment = RecipeComment.new
    respond_with_comments(status: :ok)
  end

  private

  def set_recipe
    @recipe = Recipe.find(params[:recipe_id])
  end

  def comment_params
    params.require(:recipe_comment).permit(:body, :made_it)
  end

  def respond_with_comments(status:)
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: turbo_stream.replace(
          "recipe_comments_#{@recipe.id}",
          partial: 'recipes/comments_section',
          locals: { recipe: @recipe, comments: @comments, new_comment: @new_comment }
        ), status: status
      end
      format.html { redirect_back fallback_location: recipe_path(@recipe) }
    end
  end
end
