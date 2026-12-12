class PublicRecipesController < ApplicationController
  skip_before_action :authenticate_user!

  def index
    base_scope = Recipe.public_only
    @total_public_recipes = base_scope.count
    @average_prep_time = base_scope.average(:preparation_time)&.round || 0
    @cuisines_count = base_scope.distinct.count(:cuisine)
    @featured_recipe = base_scope.includes(:user).with_summary_stats.recent.first

    @recipes = filtered_public_recipes(base_scope).to_a
    @pantry_matches = user_signed_in? ? PantryMatcherService.new(current_user).match_all(@recipes) : {}
    sort_by_pantry_readiness! if user_signed_in? && params[:ready] == '1'
  end

  private

  def sort_by_pantry_readiness!
    @recipes.sort_by! { |r| -(@pantry_matches[r.id]&.readiness_percent || 0) }
  end

  def filtered_public_recipes(base_scope)
    base_scope
      .includes(:user)
      .with_summary_stats
      .filter_by_query(params[:q])
      .filter_by_cuisine(params[:cuisine])
      .filter_by_difficulty(params[:difficulty])
      .filter_by_max_time(params[:max_time])
      .recent
  end
end
