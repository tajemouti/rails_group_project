require 'yaml'

module DemoSeedCatalog
  CATALOG_PATH = Rails.root.join('db/seeds/catalog.yml')

  def self.data
    @data ||= YAML.safe_load_file(CATALOG_PATH, symbolize_names: true)
  end

  def self.demo_foods
    data[:demo_foods]
  end

  def self.demo_recipes
    data[:demo_recipes]
  end

  def self.community_recipes
    data[:community_recipes]
  end
end
