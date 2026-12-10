source 'https://rubygems.org'

ruby '3.4.9'

gem 'pg', '~> 1.5'
gem 'puma', '>= 6.0'
gem 'rails', '~> 7.2.2'
gem 'sprockets-rails'

# Frontend: Tailwind CSS v4 + Hotwire (Importmap, Turbo, Stimulus)
gem 'importmap-rails'
gem 'stimulus-rails'
gem 'tailwindcss-rails', '~> 4.0'
gem 'turbo-rails'

# JSON & Stdlib compatibility for Ruby 3.4 + Rails 7.2
gem 'csv'
gem 'jbuilder'
gem 'json', '~> 2.10'

# Auth & Authorization
gem 'cancancan', '~> 3.6'
gem 'devise', '~> 4.9'

# Reduces boot times through caching; required in config/boot.rb
gem 'bootsnap', require: false

# Windows does not include zoneinfo files, so bundle the tzinfo-data gem
gem 'tzinfo-data', platforms: %i[windows jruby]

group :development, :test do
  gem 'debug', platforms: %i[mri windows]
  gem 'factory_bot_rails'
  gem 'rspec-rails', '~> 7.1'
  gem 'rubocop', '>= 1.65', '< 2.0', require: false
  gem 'shoulda-matchers', '~> 6.4'
end

group :development do
  gem 'web-console'
end

group :test do
  gem 'capybara'
end
