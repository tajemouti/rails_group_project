module Users
  class PasswordsController < Devise::PasswordsController
    def create
      if Rails.env.production? && !ActionMailer::Base.perform_deliveries
        Rails.logger.warn('[PasswordReset] Mail delivery is not configured in production.')
        redirect_to new_user_password_path, alert: t('passwords.delivery_error')
        return
      end

      super
    rescue StandardError => e
      Rails.logger.error("[PasswordReset] #{e.class}: #{e.message}")
      redirect_to new_user_password_path, alert: t('passwords.delivery_error')
    end
  end
end
