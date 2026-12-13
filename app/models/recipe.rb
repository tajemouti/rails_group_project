class Recipe < ApplicationRecord
  CUISINES = %w[
    Moroccan Mediterranean Italian French Levantine
    Japanese Indian Mexican American Dessert
  ].freeze
  DIFFICULTIES = %w[Easy Medium Chef].freeze
  IMAGE_KEYS = %w[
    tagine focaccia seabass ratatouille risotto
    shakshuka aubergine pesto tart
  ].freeze

  belongs_to :user
  has_many :recipe_foods, foreign_key: :recipe_id, dependent: :destroy, inverse_of: :recipe
  has_many :foods, through: :recipe_foods
  has_many :meal_plan_entries, dependent: :destroy
  has_many :recipe_likes, dependent: :destroy
  has_many :recipe_comments, dependent: :destroy
  has_many :recipe_bookmarks, dependent: :destroy

  accepts_nested_attributes_for :recipe_foods,
                                allow_destroy: true,
                                reject_if: ->(attrs) { attrs['ingredient_name'].blank? && attrs['food_id'].blank? }

  validates :name, :preparation_time, :cooking_time, :description, presence: true
  validates :preparation_time, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :cooking_time, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :servings, numericality: { only_integer: true, greater_than: 0, less_than_or_equal_to: 24 }
  validates :cuisine, presence: true, length: { maximum: 60 }
  validates :difficulty, inclusion: { in: DIFFICULTIES }, allow_blank: true

  def self.available_cuisines
    (CUISINES + distinct.where.not(cuisine: [nil, '']).pluck(:cuisine))
      .map(&:strip)
      .reject(&:blank?)
      .uniq
      .sort_by(&:downcase)
  end

  def self.cuisines_in_scope(scope)
    scope.distinct.where.not(cuisine: [nil, '']).pluck(:cuisine)
      .map(&:strip)
      .reject(&:blank?)
      .uniq
      .sort_by(&:downcase)
  end

  scope :public_only, -> { where(public: true) }
  scope :visible_public_for, lambda { |viewer = nil|
    sandbox_ids = User.where(demo_sandbox: true)
    sandbox_ids = sandbox_ids.where.not(id: viewer.id) if viewer.present?
    where(public: true).where.not(user_id: sandbox_ids)
  }
  scope :recent, -> { order(updated_at: :desc) }
  scope :with_summary_stats, lambda {
    left_joins(recipe_foods: :food)
      .select(
        'recipes.*',
        'COUNT(recipe_foods.id) AS total_food_items_count',
        'COALESCE(SUM(recipe_foods.quantity * COALESCE(NULLIF(recipe_foods.unit_price, 0), foods.price, 0)), 0) ' \
        'AS total_food_price_sum'
      )
      .group('recipes.id')
  }
  scope :community_shared, -> { where("external_source IS NULL OR external_source != 'themealdb'") }
  scope :catalog_only, -> { where(external_source: 'themealdb') }
  scope :from_chefs, ->(user_ids) { where(user_id: user_ids) }
  scope :filter_by_query, lambda { |query|
    return all if query.blank?

    pattern = "%#{sanitize_sql_like(query.strip)}%"
    matching_rf_ids = RecipeFood.where(
      'recipe_foods.ingredient_name ILIKE :q OR CAST(recipe_foods.translations AS TEXT) ILIKE :q', q: pattern
    ).select(:recipe_id)
    where(
      'recipes.name ILIKE :q OR recipes.description ILIKE :q OR recipes.cuisine ILIKE :q ' \
      'OR CAST(recipes.translations AS TEXT) ILIKE :q OR recipes.id IN (:rf_ids)',
      q: pattern, rf_ids: matching_rf_ids
    )
  }
  scope :filter_by_cuisine, ->(cuisine) { cuisine.present? ? where(cuisine: cuisine) : all }
  scope :filter_by_difficulty, ->(difficulty) { difficulty.present? ? where(difficulty: difficulty) : all }
  scope :filter_by_max_time, lambda { |max_time|
    return all if max_time.blank? || max_time.to_i <= 0

    where('(recipes.preparation_time + recipes.cooking_time) <= ?', max_time.to_i)
  }

  def self.calculate_total_amount(recipe)
    recipe.total_price
  end

  def localized_name(locale = I18n.locale)
    translated_field('name', locale).presence || name
  end

  def localized_description(locale = I18n.locale)
    translated_field('description', locale).presence || description
  end

  def localized_steps(locale = I18n.locale)
    translated_field('steps', locale).presence || steps
  end

  def localized_cuisine(locale = I18n.locale)
    translated_field('cuisine', locale).presence || I18n.t("cuisines.#{cuisine}", default: cuisine, locale: locale)
  end

  def total_time
    preparation_time.to_i + cooking_time.to_i
  end

  def total_food_items
    if has_attribute?(:total_food_items_count)
      self[:total_food_items_count].to_i
    else
      recipe_foods.size
    end
  end

  def catalog_recipe?
    external_source == 'themealdb'
  end

  def total_price
    if has_attribute?(:total_food_price_sum)
      self[:total_food_price_sum].to_f.round
    else
      recipe_foods.includes(:food).sum(&:line_total).round
    end
  end

  def step_list(locale = I18n.locale)
    raw = localized_steps(locale)
    return [] if raw.blank?

    raw.split(/\r?\n+/).map(&:strip).reject(&:blank?)
  end

  def image_path
    if image_url.present? && image_url.start_with?('https://', 'http://', '/images/recipes/', 'data:image/')
      return image_url
    end
    return '/images/recipes/default-dish.jpg' unless IMAGE_KEYS.include?(image_key)

    "/images/recipes/#{image_key}.jpg"
  end

  private

  def translated_field(field, locale)
    return nil if translations.blank?

    translations.dig(locale.to_s, field)
  end
end
