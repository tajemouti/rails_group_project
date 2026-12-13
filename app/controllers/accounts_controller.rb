class AccountsController < ApplicationController
  TABS = %w[profile cookbook liked network admin].freeze

  def show
    @tab = resolved_tab
    load_studio_stats
    load_tab_data
  end

  def update
    if current_user.update(account_params)
      redirect_to account_path(tab: 'profile'), notice: t('account.profile_updated')
    else
      @tab = 'profile'
      load_studio_stats
      render :show, status: :unprocessable_entity
    end
  end

  private

  def resolved_tab
    candidate = params[:tab].to_s
    return 'profile' if candidate == 'admin' && !current_user.super_admin?

    TABS.include?(candidate) ? candidate : 'profile'
  end

  def account_params
    params.require(:user).permit(:name, :bio, :avatar_url, :culinary_specialty, :location)
  end

  def load_studio_stats
    @recipes_count = current_user.recipes.count
    @followers_count = current_user.followers.count
    @following_count = current_user.following_chefs.count
    @saved_count = current_user.bookmarked_recipes.count
    @likes_received = current_user.recipes.sum(:likes_count)
  end

  def load_tab_data
    case @tab
    when 'cookbook'
      @saved_recipes = current_user.bookmarked_recipes.includes(:user).with_summary_stats.recent
      preload_social_ids(@saved_recipes)
    when 'liked'
      @liked_recipes = current_user.liked_recipes.includes(:user).with_summary_stats.recent
      preload_social_ids(@liked_recipes)
    when 'network'
      @following_chefs = current_user.following_chefs.order(:name)
      @follower_chefs = current_user.followers.order(:name)
    when 'admin'
      load_admin_console_data if current_user.super_admin?
    end
  end

  def preload_social_ids(recipes)
    ids = recipes.map(&:id)
    @liked_recipe_ids = current_user.recipe_likes.where(recipe_id: ids).pluck(:recipe_id).to_set
    @bookmarked_recipe_ids = current_user.recipe_bookmarks.where(recipe_id: ids).pluck(:recipe_id).to_set
  end

  def load_admin_console_data
    @admin_stats = {
      users: User.where(demo_sandbox: false).count,
      recipes: Recipe.count,
      public_recipes: Recipe.public_only.count,
      comments: RecipeComment.count
    }
    @recent_comments = RecipeComment.includes(:user, :recipe).recent.limit(12)
    @recent_community_recipes = Recipe.community_shared.includes(:user).recent.limit(12)
  end
end
