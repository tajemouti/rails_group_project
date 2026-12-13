class RecipeComment < ApplicationRecord
  belongs_to :user
  belongs_to :recipe, counter_cache: :comments_count

  validates :body, presence: true, length: { maximum: 1000 }

  scope :recent, -> { order(created_at: :desc) }
  scope :newest_first, -> { recent }
end
