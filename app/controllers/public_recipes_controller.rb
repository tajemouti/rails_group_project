class PublicRecipesController < ApplicationController
  skip_before_action :authenticate_user!
  before_action :authorize_super_admin!, only: %i[import_more import_single]

  DESKTOP_PER_PAGE = 6
  MOBILE_PER_PAGE = 4

  def index
    base_scope = Recipe.visible_public_for(current_user)
    load_hero_stats(base_scope)
    @community_recipes = load_community_recipes(base_scope)

    catalog_scope = active_filters? ? base_scope : base_scope.catalog_only
    catalog_scope = apply_following_filter(catalog_scope)
    all_matching = filtered_public_recipes(catalog_scope).to_a
    @pantry_matches = compute_pantry_matches(all_matching + @community_recipes)
    sort_by_pantry_readiness!(all_matching) if user_signed_in? && params[:ready] == '1'

    @per_page = resolved_per_page
    @viewport_mode = @per_page == MOBILE_PER_PAGE ? 'mobile' : 'desktop'
    paginate_recipes(all_matching)
    preload_social_state(@recipes + @community_recipes)
  end

  def import_more
    owner = DemoAccountSeeder.ensure_catalog_chef!
    imported = ThemealdbImporterService.new(owner: owner, count: 4).call

    if imported.any?
      redirect_to public_recipes_path, notice: t('catalog.imported_success', count: imported.size)
    else
      redirect_to public_recipes_path, alert: t('catalog.imported_none')
    end
  end

  def live_search
    query = params[:q].to_s.strip
    base_scope = Recipe.visible_public_for(current_user)
    local_recipes = filtered_public_recipes(base_scope).limit(6).to_a
    remote_meals = current_user&.super_admin? ? fetch_remote_search_matches(query) : []

    render json: {
      local: local_recipes.map { |r| serialize_local_recipe(r) },
      remote: remote_meals
    }
  end

  def import_single
    owner = DemoAccountSeeder.ensure_catalog_chef!
    recipe = ThemealdbImporterService.new(owner: owner, count: 1).import_by_id(params[:id_meal])
    return render json: { error: t('catalog.imported_none') }, status: :unprocessable_entity unless recipe

    respond_to do |format|
      format.json { render json: { id: recipe.id, url: recipe_path(recipe) }, status: :created }
      format.html { redirect_to recipe_path(recipe), notice: t('catalog.imported_success', count: 1) }
    end
  end

  private

  def authorize_super_admin!
    return if current_user&.super_admin?

    respond_to do |format|
      format.json { render json: { error: t('flash.unauthorized') }, status: :forbidden }
      format.html { redirect_to public_recipes_path, alert: t('flash.unauthorized') }
    end
  end

  def apply_following_filter(scope)
    return scope unless user_signed_in? && params[:following] == '1'

    scope.from_chefs(current_user.following_chefs.select(:id))
  end

  def preload_social_state(recipes)
    return unless user_signed_in?

    ids = recipes.map(&:id).uniq
    @liked_recipe_ids = current_user.recipe_likes.where(recipe_id: ids).pluck(:recipe_id).to_set
    @bookmarked_recipe_ids = current_user.recipe_bookmarks.where(recipe_id: ids).pluck(:recipe_id).to_set
  end

  def fetch_remote_search_matches(query)
    return [] if query.length < 2

    owner = DemoAccountSeeder.ensure_catalog_chef!
    ThemealdbImporterService.new(owner: owner).search_remote(query, locale: I18n.locale, limit: 5)
  end

  def serialize_local_recipe(recipe)
    {
      id: recipe.id,
      name: recipe.localized_name,
      cuisine: recipe.localized_cuisine,
      total_time: recipe.total_time,
      image_url: helpers.recipe_image_path(recipe),
      url: recipe_path(recipe)
    }
  end

  def load_hero_stats(base_scope)
    @total_public_recipes = base_scope.count
    @average_prep_time = base_scope.average(:preparation_time)&.round || 0
    @cuisines_count = base_scope.distinct.count(:cuisine)
    @available_cuisines = Recipe.cuisines_in_scope(base_scope)
    @featured_recipes = curated_featured_recipes(base_scope)
    @featured_recipe = @featured_recipes.first
  end

  def active_filters?
    %i[q cuisine difficulty max_time following].any? { |k| params[k].present? }
  end

  def load_community_recipes(base_scope)
    return [] if active_filters?

    base_scope.community_shared.includes(:user).with_summary_stats.recent.limit(12).to_a
  end

  def compute_pantry_matches(recipes)
    user_signed_in? ? PantryMatcherService.new(current_user).match_all(recipes) : {}
  end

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
