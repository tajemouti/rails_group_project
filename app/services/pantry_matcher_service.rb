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

    pantry_by_name, pantry_by_id = load_pantry_maps
    grouped = RecipeFood.includes(:food).where(recipe_id: recipe_ids).group_by(&:recipe_id)

    recipes.each_with_object({}) do |recipe, map|
      rfs = grouped[recipe.id] || []
      map[recipe.id] = compute_match(rfs, pantry_by_name, pantry_by_id)
    end
  end

  def match_one(recipe)
    match_all([recipe])[recipe.id]
  end

  private

  def load_pantry_maps
    by_name = {}
    by_id = {}
    @user.foods.pluck(:id, :food, :quantity).each do |id, name, qty|
      key = name.to_s.strip.downcase
      by_name[key] = by_name.fetch(key, 0) + qty.to_i
      by_id[id] = qty.to_i
    end
    [by_name, by_id]
  end

  def compute_match(recipe_foods, pantry_by_name, pantry_by_id)
    total = recipe_foods.size
    return Match.new(matched_count: 0, total_count: 0, missing_count: 0, readiness_percent: 0) if total.zero?

    matched = recipe_foods.count do |rf|
      available = (rf.food_id && pantry_by_id[rf.food_id]) || pantry_by_name.fetch(rf.normalized_name, 0)
      available >= rf.quantity.to_i
    end
    missing = total - matched
    percent = ((matched.to_f / total) * 100).round
    Match.new(matched_count: matched, total_count: total, missing_count: missing, readiness_percent: percent)
  end
end
