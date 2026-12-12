class DemoSessionsController < ApplicationController
  skip_before_action :authenticate_user!

  def create
    DemoSandboxCleaner.destroy_sandbox!(current_user) if current_user&.demo_sandbox?
    demo_user = DemoAccountSeeder.create_ephemeral_sandbox!
    sign_in(:user, demo_user)
    redirect_to safe_redirect_target, notice: t('flash.demo_signed_in', name: demo_user.name)
  end

  def reset
    previous = current_user if current_user&.demo_sandbox?
    sign_out(:user) if previous
    DemoSandboxCleaner.destroy_sandbox!(previous)

    demo_user = DemoAccountSeeder.create_ephemeral_sandbox!
    sign_in(:user, demo_user)
    redirect_back(fallback_location: recipes_path, notice: t('flash.demo_reset'))
  end

  private

  def safe_redirect_target
    target = params[:redirect_to].to_s
    return target if target.start_with?('/') && !target.start_with?('//')

    recipes_path
  end
end
