require 'json'
require 'net/http'
require 'uri'

class ThemealdbImporterService
  API_BASE = 'https://www.themealdb.com/api/json/v1/1'.freeze
  AREAS = %w[
    Moroccan Italian French Egyptian Tunisian Greek
    Japanese Indian Mexican Turkish Spanish American Thai Chinese
  ].freeze
  UNIT_TRANSLATIONS = {
    'g' => { fr: 'g', ar: 'غ' },
    'kg' => { fr: 'kg', ar: 'كغ' },
    'ml' => { fr: 'ml', ar: 'مل' },
    'l' => { fr: 'L', ar: 'لتر' },
    'pcs' => { fr: 'pièces', ar: 'حبة' },
    'tbsp' => { fr: 'c. à soupe', ar: 'ملعقة كبيرة' },
    'tsp' => { fr: 'c. à café', ar: 'ملعقة صغيرة' },
    'cups' => { fr: 'tasses', ar: 'كوب' },
    'cloves' => { fr: 'gousses', ar: 'فص' },
    'bunch' => { fr: 'botte', ar: 'حزمة' }
  }.freeze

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

      meal = fetch_json("#{API_BASE}/lookup.php?i=#{meal_id}")&.dig('meals', 0)
      next unless valid_meal?(meal)

      recipe = persist_meal(meal)
      imported << recipe if recipe
    end

    imported
  end

  private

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
    translated = translate_meal(parsed)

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
    Rails.logger.warn("[TheMealdbImporterService] Skipping meal #{meal['idMeal']}: #{e.message}")
    nil
  end

  def attach_ingredients!(recipe, ingredients, trans_map)
    ingredients.each do |ing|
      food = @owner.foods.find_or_initialize_by(food: ing[:name])
      food.measurement_unit = ing[:measurement_unit] if food.new_record?
      food.quantity = 0 if food.new_record?
      food.price = ing[:price]
      food.translations = trans_map[ing[:name]] || {}
      food.save!

      rf = recipe.recipe_foods.find_or_initialize_by(food: food)
      rf.quantity = ing[:quantity]
      rf.save!
    end
  end

  def translate_meal(parsed)
    en_entry = { 'name' => parsed[:name], 'description' => parsed[:description], 'steps' => parsed[:steps] }
    fr_entry, fr_ings = translate_bundle(parsed, 'fr')
    ar_entry, ar_ings = translate_bundle(parsed, 'ar')

    ing_trans = parsed[:ingredients].each_with_index.with_object({}) do |(ing, idx), acc|
      u_map = Food::UNIT_TRANSLATIONS[ing[:measurement_unit].to_s.downcase] || {}
      fr_unit = u_map['fr'] || ing[:measurement_unit]
      ar_unit = u_map['ar'] || ing[:measurement_unit]
      acc[ing[:name]] = {
        'en' => { 'name' => ing[:name], 'measurement_unit' => ing[:measurement_unit] },
        'fr' => { 'name' => fr_ings[idx].presence || ing[:name], 'measurement_unit' => fr_unit },
        'ar' => { 'name' => ar_ings[idx].presence || ing[:name], 'measurement_unit' => ar_unit }
      }
    end

    {
      recipe_translations: { 'en' => en_entry, 'fr' => fr_entry, 'ar' => ar_entry },
      ingredient_translations: ing_trans
    }
  end

  def translate_bundle(parsed, lang)
    ing_names = parsed[:ingredients].map { |i| i[:name] }
    joined_meta = ([parsed[:name], parsed[:description]] + ing_names).join("\n")
    translated_meta = translate_text(joined_meta, lang).split("\n")
    entry = {
      'name' => translated_meta[0].presence || parsed[:name],
      'description' => translated_meta[1].presence || parsed[:description],
      'steps' => translate_text(parsed[:steps], lang)
    }
    [entry, translated_meta.drop(2)]
  end

  def translate_text(text, lang)
    return text if text.blank?

    uri = URI(
      "https://translate.googleapis.com/translate_a/single?client=gtx&sl=en&tl=#{lang}&dt=t" \
      "&q=#{URI.encode_www_form_component(text.slice(0, 1800))}"
    )
    res = fetch_raw(uri)
    return text if res.blank?

    Array(JSON.parse(res)[0]).map { |seg| seg[0] }.join.presence || text
  rescue StandardError
    text
  end

  def fetch_json(url)
    body = fetch_raw(URI(url))
    body.present? ? JSON.parse(body) : nil
  rescue JSON::ParserError
    nil
  end

  def fetch_raw(uri)
    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = uri.scheme == 'https'
    http.open_timeout = 5
    http.read_timeout = 10
    res = http.request(Net::HTTP::Get.new(uri))
    res.is_a?(Net::HTTPSuccess) ? res.body : nil
  rescue StandardError
    nil
  end
end
