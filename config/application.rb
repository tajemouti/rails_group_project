require_relative 'boot'

require 'rails/all'

Bundler.require(*Rails.groups)

module RailsGroupProject
  class Application < Rails::Application
    config.load_defaults 7.2
    config.autoload_lib(ignore: %w[assets tasks])

    config.i18n.available_locales = %i[en fr ar]
    config.i18n.default_locale = :en
    config.i18n.fallbacks = true
  end
end
