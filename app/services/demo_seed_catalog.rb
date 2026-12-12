require 'yaml'

module DemoSeedCatalog
  CATALOG_PATH = Rails.root.join('db/seeds/catalog.yml')
  EXTENDED_PATH = Rails.root.join('db/seeds/recipes_catalog.yml')

  def self.data
    @data ||= YAML.safe_load_file(CATALOG_PATH, symbolize_names: true)
  end

  def self.extended_recipes
    return [] unless File.exist?(EXTENDED_PATH)

    @extended_recipes ||= YAML.safe_load_file(EXTENDED_PATH, symbolize_names: true)[:recipes] || []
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
