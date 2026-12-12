class ApplicationController < ActionController::Base
  CURRENCIES = {
    'USD' => { code: 'USD', symbol: '$', rate: 1.0, suffix: false },
    'MAD' => { code: 'MAD', symbol: 'DH', rate: 10.0, suffix: true },
    'EUR' => { code: 'EUR', symbol: '€', rate: 0.92, suffix: false },
    'GBP' => { code: 'GBP', symbol: '£', rate: 0.79, suffix: false },
    'CAD' => { code: 'CAD', symbol: 'CA$', rate: 1.38, suffix: false }
  }.freeze

  before_action :set_locale
  before_action :set_currency
  before_action :authenticate_user!
  before_action :configure_permitted_parameters, if: :devise_controller?

  helper_method :current_currency, :current_currency_config, :supported_currencies

  rescue_from CanCan::AccessDenied do
    redirect_to root_path, alert: t('flash.unauthorized')
  end

  def current_currency
    @current_currency || 'USD'
  end

  def current_currency_config
    CURRENCIES.fetch(current_currency, CURRENCIES['USD'])
  end

  def supported_currencies
    CURRENCIES.keys
  end

  protected

  def set_locale
    candidate = params[:locale].presence || session[:locale].presence
    I18n.locale = %w[en fr ar].include?(candidate.to_s) ? candidate.to_sym : I18n.default_locale
    session[:locale] = I18n.locale.to_s
  end

  def set_currency
    candidate = (
      params[:currency].presence ||
      session[:currency].presence ||
      cookies[:recipe_atelier_currency].presence
    ).to_s.upcase
    @current_currency = CURRENCIES.key?(candidate) ? candidate : 'USD'
    session[:currency] = @current_currency
    cookies[:recipe_atelier_currency] = { value: @current_currency, expires: 1.year.from_now }
  end

  def configure_permitted_parameters
    devise_parameter_sanitizer.permit(:sign_up, keys: %i[name])
    devise_parameter_sanitizer.permit(:account_update, keys: %i[name])
  end

  def after_sign_in_path_for(_resource)
    recipes_path
  end
end
