class RecipeFood < ApplicationRecord
  belongs_to :recipe
  belongs_to :food, optional: true

  before_validation :snapshot_from_food

  validates :quantity, presence: true, numericality: { only_integer: true, greater_than: 0 }
  validates :ingredient_name, presence: true
  validates :food_id, uniqueness: { scope: :recipe_id }, allow_nil: true

  def display_name(locale = I18n.locale)
    translations.dig(locale.to_s, 'name').presence ||
      food&.localized_name(locale).presence ||
      ingredient_name.to_s
  end

  def display_unit(locale = I18n.locale)
    translated = translations.dig(locale.to_s, 'measurement_unit')
    if translated.present? && !(locale.to_s != 'en' && Food::UNIT_TRANSLATIONS.key?(translated.to_s.downcase))
      return translated
    end

    Food.translate_unit(measurement_unit.presence || food&.measurement_unit || 'pcs', locale)
  end

  def effective_unit_price
    val = unit_price.to_f
    val.positive? ? val.round : food&.price.to_i
  end

  def line_total
    quantity.to_i * effective_unit_price
  end

  def normalized_name
    (ingredient_name.presence || food&.food).to_s.strip.downcase
  end

  def base_name
    ingredient_name.presence || food&.food.to_s
  end

  def base_unit
    measurement_unit.presence || food&.measurement_unit || 'pcs'
  end

  private

  def snapshot_from_food
    return unless food

    self.ingredient_name = ingredient_name.presence || food.food
    self.measurement_unit = food.measurement_unit if measurement_unit.blank? || measurement_unit == 'pcs'
    self.unit_price = food.price if unit_price.to_f.zero?
    self.translations = food.translations if translations.blank?
  end
end
