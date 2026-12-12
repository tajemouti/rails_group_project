module Users
  class SessionsController < Devise::SessionsController
    def destroy
      sandbox_user = current_user if current_user&.demo_sandbox?
      super
      DemoSandboxCleaner.destroy_sandbox!(sandbox_user) if sandbox_user
    end
  end
end
