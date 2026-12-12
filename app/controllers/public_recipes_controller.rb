class PublicRecipesController < ApplicationController
  skip_before_action :authenticate_user!

  PER_PAGE = 12

  def index
    base_scope = Recipe.visible_public_for(current_user)
    @total_public_recipes = base_scope.count
    @average_prep_time = base_scope.average(:preparation_time)&.round || 0
    @cuisines_count = base_scope.distinct.count(:cuisine)
    @available_cuisines = Recipe.available_cuisines
    @featured_recipes = curated_featured_recipes(base_scope)
    @featured_recipe = @featured_recipes.first

    all_matching = filtered_public_recipes(base_scope).to_a
    @pantry_matches = user_signed_in? ? PantryMatcherService.new(current_user).match_all(all_matching) : {}
    sort_by_pantry_readiness!(all_matching) if user_signed_in? && params[:ready] == '1'

    paginate_recipes(all_matching)
  end

  private

  def sort_by_pantry_readiness!(list)
    list.sort_by! do |recipe|
      match = @pantry_matches[recipe.id]
      has_items = match&.total_count.to_i.positive? ? 0 : 1
      [has_items, -(match&.readiness_percent || 0), match&.missing_count || 999, -(match&.matched_count || 0)]
    end
  end

  def curated_featured_recipes(base_scope)
    candidates = base_scope.includes(:user).with_summary_stats.recent.limit(30).to_a
    diverse = candidates.uniq(&:cuisine).first(8)
    (diverse | candidates).first(8)
  end

  def paginate_recipes(all_matching)
    @total_filtered = all_matching.size
    @total_pages = [(@total_filtered.to_f / PER_PAGE).ceil, 1].max
    @current_page = params[:page].to_i.clamp(1, @total_pages)
    offset = (@current_page - 1) * PER_PAGE
    @recipes = all_matching.slice(offset, PER_PAGE) || []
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
