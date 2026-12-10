require 'yaml'

class CulinaryFallbackEngine
  FALLBACK_PATH = Rails.root.join('config/culinary_fallbacks.yml')
  SUPPORTED_LOCALES = %i[en fr ar].freeze

  def self.catalog
    @catalog ||= YAML.safe_load_file(FALLBACK_PATH, symbolize_names: true)
  end

  def initialize(user: nil, recipe: nil, locale: :en)
    @user = user
    @recipe = recipe
    normalized = locale.to_s.downcase.to_sym
    @locale = SUPPORTED_LOCALES.include?(normalized) ? normalized : :en
  end

  def call
    pack = self.class.catalog.fetch(@locale)
    {
      source: 'engine',
      suggestedDish: pick_suggested_dish(pack),
      smartSubstitutions: pack[:substitutions],
      chefTips: pack[:tips],
      missingEssentials: pack[:missing_essentials]
    }
  end

  private

  def pick_suggested_dish(pack)
    if @recipe.present?
      tpl = pack[:recipe_pairing]
      return {
        name: format(tpl[:name], recipe: @recipe.localized_name(@locale)),
        prepTime: tpl[:prepTime],
        description: format(tpl[:description], cuisine: @recipe.cuisine)
      }
    end

    joined = pantry_names.join(' ').downcase
    key = if joined.include?('tomato') && joined.include?('egg')
            :tomato_egg
          elsif joined.include?('rice') || joined.include?('mushroom')
            :rice_mushroom
          else
            :default
          end
    pack[:dishes][key]
  end

  def pantry_names
    @pantry_names ||= begin
      names = []
      names.concat(@recipe.recipe_foods.includes(:food).map { |rf| rf.food.food }) if @recipe.present?
      names.concat(@user.foods.where('quantity > 0').pluck(:food)) if @user.present?
      names.uniq
    end
  end
end
