class ApplicationController < ActionController::Base
  before_action :set_locale
  before_action :authenticate_user!
  before_action :configure_permitted_parameters, if: :devise_controller?

  rescue_from CanCan::AccessDenied do
    redirect_to root_path, alert: t('flash.unauthorized')
  end

  protected

  def set_locale
    candidate = params[:locale].presence || session[:locale].presence
    I18n.locale = %w[en fr ar].include?(candidate.to_s) ? candidate.to_sym : I18n.default_locale
    session[:locale] = I18n.locale.to_s
  end

  def configure_permitted_parameters
    devise_parameter_sanitizer.permit(:sign_up, keys: %i[name])
    devise_parameter_sanitizer.permit(:account_update, keys: %i[name])
  end

  def after_sign_in_path_for(_resource)
    recipes_path
  end
end
