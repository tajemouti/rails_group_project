class RecipeFood < ApplicationRecord
  belongs_to :recipe
  belongs_to :food

  validates :quantity, presence: true, numericality: { only_integer: true, greater_than: 0 }
  validates :food_id, uniqueness: { scope: :recipe_id }

  def line_total
    quantity.to_i * food.price.to_i
  end
end
