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

    where('foods.food ILIKE ?', "%#{sanitize_sql_like(query.strip)}%")
  }

  def name
    food
  end

  def in_stock?
    quantity.to_i.positive?
  end
end
