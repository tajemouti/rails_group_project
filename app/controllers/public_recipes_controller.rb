class PublicRecipesController < ApplicationController
  skip_before_action :authenticate_user!

  DESKTOP_PER_PAGE = 6
  MOBILE_PER_PAGE = 4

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

    @per_page = resolved_per_page
    @viewport_mode = @per_page == MOBILE_PER_PAGE ? 'mobile' : 'desktop'
    paginate_recipes(all_matching)
  end

  def import_more
    owner = user_signed_in? ? current_user : DemoAccountSeeder.ensure_catalog_chef!
    imported = ThemealdbImporterService.new(owner: owner, count: 4).call

    if imported.any?
      redirect_to public_recipes_path, notice: t('catalog.imported_success', count: imported.size)
    else
      redirect_to public_recipes_path, alert: t('catalog.imported_none')
    end
  end

  private

  def resolved_per_page
    return MOBILE_PER_PAGE if params[:per_page].to_s == '4'
    return DESKTOP_PER_PAGE if params[:per_page].to_s == '6'
    return MOBILE_PER_PAGE if cookies[:ra_viewport] == 'mobile'
    return DESKTOP_PER_PAGE if cookies[:ra_viewport] == 'desktop'

    request.user_agent.to_s.match?(/Mobile|Android|iPhone|iPod/i) ? MOBILE_PER_PAGE : DESKTOP_PER_PAGE
  end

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
    @total_pages = [(@total_filtered.to_f / @per_page).ceil, 1].max
    @current_page = params[:page].to_i.clamp(1, @total_pages)
    offset = (@current_page - 1) * @per_page
    @recipes = all_matching.slice(offset, @per_page) || []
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
