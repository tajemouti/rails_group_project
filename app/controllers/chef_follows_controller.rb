class ChefFollowsController < ApplicationController
  before_action :set_chef

  def create
    current_user.active_follows.find_or_create_by!(followed: @chef) if @chef.id != current_user.id
    respond_with_follow_button
  end

  def destroy
    current_user.active_follows.where(followed: @chef).destroy_all
    respond_with_follow_button
  end

  private

  def set_chef
    @chef = User.find(params[:chef_id])
  end

  def respond_with_follow_button
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: turbo_stream.replace(
          "chef_follow_#{@chef.id}",
          partial: 'chefs/follow_button',
          locals: { chef: @chef, following: current_user.following?(@chef) }
        )
      end
      format.html { redirect_back fallback_location: chef_path(@chef) }
    end
  end
end
