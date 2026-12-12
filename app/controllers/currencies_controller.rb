class CurrenciesController < ApplicationController
  skip_before_action :authenticate_user!

  def update
    chosen = params[:currency].to_s.upcase
    valid = ApplicationController::CURRENCIES.key?(chosen) ? chosen : 'MAD'
    session[:currency] = valid
    cookies[:recipe_atelier_currency] = { value: valid, expires: 1.year.from_now }
    redirect_back(fallback_location: root_path)
  end
end
