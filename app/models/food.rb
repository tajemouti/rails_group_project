class Food < ApplicationRecord
  MEASUREMENT_UNITS = %w[g kg ml l pcs tbsp tsp cups cloves bunch].freeze

  belongs_to :user
  has_many :inventory_foods, foreign_key: :food_id, dependent: :destroy
  has_many :recipe_foods, foreign_key: :food_id, dependent: :destroy

  validates :food, :measurement_unit, :price, :quantity, presence: true
  validates :price, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :quantity, numericality: { only_integer: true, greater_than_or_equal_to: 0 }

  scope :alphabetical, -> { order(Arel.sql('LOWER(food) ASC')) }
  scope :search_by_name, lambda { |query|
    return all if query.blank?

    pattern = "%#{sanitize_sql_like(query.strip)}%"
    where('foods.food ILIKE :q OR CAST(foods.translations AS TEXT) ILIKE :q', q: pattern)
  }

  def name
    food
  end

  def localized_name(locale = I18n.locale)
    translated_field('name', locale).presence || food
  end

  def localized_measurement_unit(locale = I18n.locale)
    translated_field('measurement_unit', locale).presence || measurement_unit
  end

  def in_stock?
    quantity.to_i.positive?
  end

  private

  def translated_field(field, locale)
    return nil if translations.blank?

    translations.dig(locale.to_s, field)
  end
end
