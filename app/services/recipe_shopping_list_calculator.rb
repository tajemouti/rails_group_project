class RecipeShoppingListCalculator
  Item = ShoppingListCalculator::Item

  def initialize(recipe:, user: nil, servings_multiplier: 1.0, locale: I18n.locale)
    @recipe = recipe
    @user = user
    parsed = servings_multiplier.to_f
    @multiplier = parsed.positive? ? parsed.clamp(0.25, 12.0) : 1.0
    @locale = locale.to_s
  end

  def items
    @items ||= compute_items
  end

  def total_items_count
    items.size
  end

  def total_cost
    items.sum(&:total_price)
  end

  private

  def compute_items
    by_name, by_id = load_pantry_maps
    results = @recipe.recipe_foods.includes(:food).filter_map do |recipe_food|
      build_missing_item(recipe_food, by_name, by_id)
    end
    results.sort_by { |item| item.name.downcase }
  end

  def load_pantry_maps
    foods = @user ? @user.foods.to_a : []
    [foods.index_by { |f| f.food.to_s.strip.downcase }, foods.index_by(&:id)]
  end

  def build_missing_item(recipe_food, by_name, by_id)
    pantry_food = (recipe_food.food_id && by_id[recipe_food.food_id]) || by_name[recipe_food.normalized_name]
    in_pantry = pantry_food&.quantity.to_i
    required = (recipe_food.quantity.to_f * @multiplier).ceil
    missing = required - in_pantry
    return nil unless missing.positive?

    ShoppingListCalculator.build_item(
      recipe_food: recipe_food, pantry_food: pantry_food,
      required: required, in_pantry: in_pantry, locale: @locale
    )
  end
end
