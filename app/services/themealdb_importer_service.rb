require 'json'
require 'net/http'
require 'uri'

class ThemealdbImporterService
  API_BASE = 'https://www.themealdb.com/api/json/v1/1'.freeze
  AREAS = %w[
    Moroccan Italian French Egyptian Tunisian Greek
    Japanese Indian Mexican Turkish Spanish American Thai Chinese
  ].freeze

  def initialize(owner:, count: 4, areas: AREAS)
    @owner = owner
    @count = count.to_i.clamp(1, 12)
    @areas = Array(areas)
  end

  def call
    existing_ids = Recipe.where(external_source: 'themealdb').pluck(:external_id).to_set
    candidates = collect_unimported_ids(existing_ids)
    imported = []

    candidates.each do |meal_id|
      break if imported.size >= @count

      recipe = import_by_id(meal_id)
      imported << recipe if recipe
    end

    imported
  end

  def import_by_id(meal_id)
    id_str = meal_id.to_s.strip
    return nil if id_str.blank?

    existing = Recipe.find_by(external_source: 'themealdb', external_id: id_str)
    return existing if existing && !@owner.demo_sandbox?

    meal = fetch_json("#{API_BASE}/lookup.php?i=#{URI.encode_www_form_component(id_str)}")&.dig('meals', 0)
    return nil unless valid_meal?(meal)

    persist_meal(meal)
  end

  def search_remote(query, locale: :en, limit: 5)
    english_query = ThemealdbTranslator.translate_query_to_english(query, locale)
    return [] if english_query.blank?

    data = fetch_json("#{API_BASE}/search.php?s=#{URI.encode_www_form_component(english_query)}")
    existing_ids = Recipe.where(external_source: 'themealdb').pluck(:external_id).to_set
    meals = Array(data&.dig('meals')).reject { |m| existing_ids.include?(m['idMeal'].to_s) }
    meals.first(limit).map { |meal| serialize_remote_meal(meal, locale) }
  end

  private

  def serialize_remote_meal(meal, locale)
    area = meal['strArea'].to_s.strip.presence || 'Mediterranean'
    cuisine = meal['strCategory'] == 'Dessert' ? 'Dessert' : ThemealdbMealParser.normalize_cuisine(area)
    {
      id_meal: meal['idMeal'].to_s,
      name: meal['strMeal'].to_s.strip,
      cuisine: cuisine,
      localized_cuisine: I18n.t("cuisines.#{cuisine}", default: cuisine, locale: locale),
      image_url: meal['strMealThumb'].to_s.strip
    }
  end

  def collect_unimported_ids(existing_ids)
    pool = []
    @areas.shuffle.each do |area|
      data = fetch_json("#{API_BASE}/filter.php?a=#{URI.encode_www_form_component(area)}")
      ids = Array(data&.dig('meals')).filter_map { |m| m['idMeal'].presence }
      pool.concat(ids.reject { |id| existing_ids.include?(id) || pool.include?(id) })
      break if pool.size >= @count * 3
    end
    pool.sample(@count * 2)
  end

  def valid_meal?(meal)
    meal.is_a?(Hash) && meal['strMeal'].present? && meal['strMealThumb'].present? && meal['strInstructions'].present?
  end

  def persist_meal(meal)
    parsed = ThemealdbMealParser.parse(meal)
    translated = ThemealdbTranslator.translate_meal(parsed)

    ActiveRecord::Base.transaction do
      ext_id = @owner.demo_sandbox? ? "sandbox_#{@owner.id}_#{parsed[:external_id]}" : parsed[:external_id]
      recipe = @owner.recipes.create!(
        name: parsed[:name], description: parsed[:description], steps: parsed[:steps],
        cuisine: parsed[:cuisine], difficulty: parsed[:difficulty], servings: parsed[:servings],
        preparation_time: parsed[:preparation_time], cooking_time: parsed[:cooking_time],
        public: true, image_url: parsed[:image_url],
        external_source: 'themealdb', external_id: ext_id,
        translations: translated[:recipe_translations]
      )
      attach_ingredients!(recipe, parsed[:ingredients], translated[:ingredient_translations])
      recipe
    end
  rescue ActiveRecord::RecordInvalid, ActiveRecord::RecordNotUnique => e
    Rails.logger.error("[TheMealDB Import] Skipping meal #{meal['idMeal']}: #{e.message}")
    nil
  end

  def attach_ingredients!(recipe, ingredients, trans_map)
    ingredients.each do |ing|
      trans = trans_map[ing[:name]] || {}
      food = upsert_food_for_ingredient!(ing, trans)
      rf = recipe.recipe_foods.find_or_initialize_by(food: food)
      rf.assign_attributes(
        quantity: ing[:quantity], ingredient_name: ing[:name],
        measurement_unit: ing[:measurement_unit], unit_price: ing[:price], translations: trans
      )
      rf.save!
    end
  end

  def upsert_food_for_ingredient!(ing, trans)
    food = @owner.foods.find_or_initialize_by(food: ing[:name])
    food.measurement_unit = ing[:measurement_unit] if food.new_record?
    food.quantity = 0 if food.new_record?
    food.price = ing[:price]
    food.translations = trans
    food.save!
    food
  end

  def fetch_json(url)
    uri = URI(url)
    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = uri.scheme == 'https'
    http.open_timeout = 5
    http.read_timeout = 10
    res = http.request(Net::HTTP::Get.new(uri))
    res.is_a?(Net::HTTPSuccess) ? JSON.parse(res.body) : nil
  rescue StandardError
    nil
  end
end
