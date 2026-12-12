class PantryMatcherService
  Match = Struct.new(:matched_count, :total_count, :missing_count, :readiness_percent, keyword_init: true) do
    def ready?
      total_count.positive? && missing_count.zero?
    end
  end

  def initialize(user)
    @user = user
  end

  def match_all(recipes)
    return {} if @user.blank?

    recipe_ids = recipes.map(&:id)
    return {} if recipe_ids.empty?

    pantry = pantry_stock_by_name
    grouped = RecipeFood.includes(:food).where(recipe_id: recipe_ids).group_by(&:recipe_id)

    recipes.each_with_object({}) do |recipe, map|
      rfs = grouped[recipe.id] || []
      map[recipe.id] = compute_match(rfs, pantry)
    end
  end

  def match_one(recipe)
    match_all([recipe])[recipe.id]
  end

  private

  def pantry_stock_by_name
    @pantry_stock_by_name ||= @user.foods.pluck(:food, :quantity).each_with_object({}) do |(name, qty), acc|
      key = name.to_s.strip.downcase
      acc[key] = acc.fetch(key, 0) + qty.to_i
    end
  end

  def compute_match(recipe_foods, pantry)
    total = recipe_foods.size
    return Match.new(matched_count: 0, total_count: 0, missing_count: 0, readiness_percent: 0) if total.zero?

    matched = recipe_foods.count do |rf|
      key = rf.food.food.to_s.strip.downcase
      pantry.fetch(key, 0) >= rf.quantity.to_i
    end
    missing = total - matched
    percent = ((matched.to_f / total) * 100).round
    Match.new(matched_count: matched, total_count: total, missing_count: missing, readiness_percent: percent)
  end
end
