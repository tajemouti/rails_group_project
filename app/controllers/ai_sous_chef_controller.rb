class AiSousChefController < ApplicationController
  skip_before_action :authenticate_user!

  def create
    recipe = find_accessible_recipe(params[:recipe_id])
    @guidance = AiSousChefService.new(
      user: current_user,
      recipe: recipe,
      locale: I18n.locale,
      focus: params[:focus]
    ).call

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: turbo_stream.replace(
          'ai_sous_chef_result',
          partial: 'ai_sous_chef/result',
          formats: [:html],
          locals: { guidance: @guidance }
        )
      end
      format.html { render partial: 'ai_sous_chef/result', locals: { guidance: @guidance }, layout: false }
      format.json { render json: @guidance }
    end
  end

  private

  def find_accessible_recipe(recipe_id)
    return nil if recipe_id.blank?

    recipe = Recipe.find_by(id: recipe_id)
    return nil unless recipe && can?(:read, recipe)

    recipe
  end
end
