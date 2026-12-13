class WeeklyShoppingListCalculator
  Item = ShoppingListCalculator::Item

  def initialize(user, locale: I18n.locale)
    @user = user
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
    results = aggregate_needed_ingredients.values.filter_map do |entry|
      build_missing_item(entry, by_name, by_id)
    end
    results.sort_by { |item| item.name.downcase }
  end

  def load_pantry_maps
    foods = @user.foods.to_a
    [foods.index_by { |f| f.food.to_s.strip.downcase }, foods.index_by(&:id)]
  end

  def build_missing_item(entry, by_name, by_id)
    pantry_food = (entry[:food_id] && by_id[entry[:food_id]]) || by_name[entry[:key]]
    in_pantry = pantry_food&.quantity.to_i
    required = entry[:required].ceil
    missing = required - in_pantry
    return nil unless missing.positive?

    ShoppingListCalculator.build_item(
      recipe_food: entry[:rf], pantry_food: pantry_food,
      required: required, in_pantry: in_pantry, locale: @locale
    )
  end

  def aggregate_needed_ingredients
    entries = @user.meal_plan_entries.includes(recipe: { recipe_foods: :food })
    entries.each_with_object({}) do |plan_entry, acc|
      mult = plan_entry.servings_multiplier.to_f
      plan_entry.recipe.recipe_foods.each do |rf|
        key = rf.normalized_name
        next if key.blank?

        acc[key] ||= { key: key, rf: rf, food_id: rf.food_id, required: 0.0 }
        acc[key][:required] += rf.quantity.to_f * mult
      end
    end
  end
end
