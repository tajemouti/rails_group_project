class User < ApplicationRecord
  SUPER_ADMIN_EMAIL = 'tajemouti@gmail.com'.freeze
  ROLES = %w[user super_admin].freeze

  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  has_many :foods, foreign_key: :user_id, dependent: :destroy
  has_many :recipes, foreign_key: :user_id, dependent: :destroy
  has_many :inventories, foreign_key: :user_id, dependent: :destroy
  has_many :meal_plan_entries, dependent: :destroy

  has_many :recipe_likes, dependent: :destroy
  has_many :liked_recipes, through: :recipe_likes, source: :recipe
  has_many :recipe_comments, dependent: :destroy
  has_many :recipe_bookmarks, dependent: :destroy
  has_many :bookmarked_recipes, through: :recipe_bookmarks, source: :recipe

  has_many :active_follows, class_name: 'ChefFollow', foreign_key: :follower_id, dependent: :destroy
  has_many :following_chefs, through: :active_follows, source: :followed
  has_many :passive_follows, class_name: 'ChefFollow', foreign_key: :followed_id, dependent: :destroy
  has_many :followers, through: :passive_follows, source: :follower

  validates :name, :email, presence: true
  validates :role, inclusion: { in: ROLES }
  validates :bio, length: { maximum: 600 }, allow_blank: true
  validates :culinary_specialty, :location, length: { maximum: 80 }, allow_blank: true

  before_save :enforce_super_admin_role

  def super_admin?
    role == 'super_admin'
  end

  def chef_rank
    return :super_admin if super_admin?

    published = recipes.where(public: true).count
    received_likes = recipes.sum(:likes_count)
    return :executive_chef if published >= 5 || received_likes >= 15
    return :sous_chef if published >= 2 || received_likes >= 5

    :home_chef
  end

  def following?(other_user)
    return false if other_user.blank? || other_user.id == id

    active_follows.exists?(followed_id: other_user.id)
  end

  def liked?(recipe)
    recipe_likes.exists?(recipe_id: recipe.id)
  end

  def bookmarked?(recipe)
    recipe_bookmarks.exists?(recipe_id: recipe.id)
  end

  def safe_avatar_url
    url = avatar_url.to_s.strip
    return url if url.start_with?('https://', 'http://', 'data:image/')

    nil
  end

  def initials
    name.to_s.strip.split.first(2).map { |w| w[0] }.join.upcase.presence || 'C'
  end

  private

  def enforce_super_admin_role
    self.role = 'super_admin' if email&.downcase == SUPER_ADMIN_EMAIL
  end
end
