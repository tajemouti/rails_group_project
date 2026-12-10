class DemoSessionsController < ApplicationController
  skip_before_action :authenticate_user!

  def create
    demo_user = DemoAccountSeeder.ensure_demo_chef!
    sign_in(:user, demo_user)
    redirect_to recipes_path, notice: t('flash.demo_signed_in', name: demo_user.name)
  end
end
