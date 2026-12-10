class LocalesController < ApplicationController
  skip_before_action :authenticate_user!

  def update
    chosen = params[:locale].to_s
    session[:locale] = %w[en fr ar].include?(chosen) ? chosen : 'en'
    redirect_back(fallback_location: root_path)
  end
end
