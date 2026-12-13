class ChefsController < ApplicationController
  skip_before_action :authenticate_user!

  def show
    @chef = User.find(params[:id])
    @recipes = @chef.recipes.where(public: true).includes(:user).with_summary_stats.recent
    @followers_count = @chef.followers.count
    @following_count = @chef.following_chefs.count
    @likes_received = @chef.recipes.sum(:likes_count)

    return unless user_signed_in?

    ids = @recipes.map(&:id)
    @liked_recipe_ids = current_user.recipe_likes.where(recipe_id: ids).pluck(:recipe_id).to_set
    @bookmarked_recipe_ids = current_user.recipe_bookmarks.where(recipe_id: ids).pluck(:recipe_id).to_set
  end
end
