class RecipeLike < ApplicationRecord
  belongs_to :user
  belongs_to :recipe, counter_cache: :likes_count

  validates :user_id, uniqueness: { scope: :recipe_id }
end
