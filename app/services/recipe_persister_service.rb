require 'json'

class RecipePersisterService
  def initialize(user:, params:)
    @user = user
    @params = params
  end

  def call
    ActiveRecord::Base.transaction do
      recipe = @user.recipes.create!(recipe_attributes)
      attach_ingredients!(recipe)
      recipe
    end
  end

  private

  def recipe_attributes
    {
      name: @params[:name].to_s.strip,
      description: @params[:description].to_s.strip,
      steps: @params[:steps].to_s.strip,
      cuisine: valid_cuisine(@params[:cuisine]),
      difficulty: valid_difficulty(@params[:difficulty]),
      preparation_time: @params[:preparation_time].to_i,
      cooking_time: @params[:cooking_time].to_i,
      servings: (@params[:servings].presence || 4).to_i,
      public: ActiveModel::Type::Boolean.new.cast(@params.fetch(:public, true)),
      image_url: sanitize_image_url(@params[:image_url]),
      translations: parse_translations(@params[:translations_json] || @params[:translations])
    }
  end

  def attach_ingredients!(recipe)
    raw_ingredients = @params[:ingredients]
    list = raw_ingredients.is_a?(Hash) ? raw_ingredients.values : Array(raw_ingredients)

    list.each do |entry|
      food = find_or_create_food!(entry)
      rf = recipe.recipe_foods.find_or_initialize_by(food: food)
      qty = entry[:quantity].to_i
      rf.quantity = rf.persisted? ? rf.quantity + qty : qty
      rf.save!
    end
  end

  def find_or_create_food!(entry)
    name = entry[:name].to_s.strip
    trans = parse_translations(entry[:translations_json] || entry[:translations])
    existing = @user.foods.where('LOWER(food) = ?', name.downcase).first
    if existing.present?
      if trans.present? && existing.translations.blank?
        existing.update!(translations: existing.translations.merge(trans))
      end
      return existing
    end

    unit = entry[:measurement_unit].to_s.strip
    unit = 'pcs' unless Food::MEASUREMENT_UNITS.include?(unit)

    @user.foods.create!(
      food: name, measurement_unit: unit, price: entry[:price].to_i, quantity: 0, translations: trans
    )
  end

  def parse_translations(raw)
    return raw.deep_stringify_keys if raw.is_a?(Hash)
    return {} if raw.blank?

    parsed = JSON.parse(raw.to_s)
    parsed.is_a?(Hash) ? parsed : {}
  rescue JSON::ParserError
    {}
  end

  def valid_cuisine(value)
    Recipe::CUISINES.include?(value) ? value : 'Mediterranean'
  end

  def valid_difficulty(value)
    Recipe::DIFFICULTIES.include?(value) ? value : 'Medium'
  end

  def sanitize_image_url(url)
    cleaned = url.to_s.strip
    return nil if cleaned.blank?
    return cleaned if cleaned.start_with?('https://', 'http://', '/images/recipes/', 'data:image/')

    nil
  end
end
