require 'yaml'

module DemoSeedCatalog
  CATALOG_PATH = Rails.root.join('db/seeds/catalog.yml')
  THEMEALDB_PATH = Rails.root.join('db/seeds/themealdb_catalog.yml')

  def self.data
    @data ||= YAML.safe_load_file(CATALOG_PATH, symbolize_names: true)
  end

  def self.themealdb_recipes
    return [] unless File.exist?(THEMEALDB_PATH)

    @themealdb_recipes ||= YAML.safe_load_file(THEMEALDB_PATH, symbolize_names: true)[:recipes] || []
  end

  def self.demo_foods
    data[:demo_foods] || []
  end
end
