class DemoSandboxCleaner
  def self.purge_expired!
    User.where(demo_sandbox: true)
      .where('demo_expires_at < ?', Time.current)
      .find_each(&:destroy!)
  rescue StandardError
    nil
  end

  def self.destroy_sandbox!(user)
    return unless user&.demo_sandbox?

    user.destroy!
  rescue StandardError
    nil
  end
end
