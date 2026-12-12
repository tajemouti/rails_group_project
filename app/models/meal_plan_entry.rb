class MealPlanEntry < ApplicationRecord
  MEAL_SLOTS = %w[breakfast lunch dinner].freeze
  DAYS = (0..6).to_a.freeze

  belongs_to :user
  belongs_to :recipe

  validates :day_of_week, presence: true, inclusion: { in: DAYS }
  validates :meal_slot, presence: true, inclusion: { in: MEAL_SLOTS }
  validates :servings_multiplier, numericality: { greater_than: 0, less_than_or_equal_to: 10 }

  scope :ordered, -> { order(:day_of_week, :created_at) }
end
