class WeeklyShoppingListCalculator
  Item = ShoppingListCalculator::Item

  def initialize(user, locale: I18n.locale)
    @user = user
    @locale = locale.to_s
  end

  def items
    @items ||= begin
      pantry_by_name = @user.foods.index_by { |f| f.food.to_s.strip.downcase }
      needed = aggregate_needed_ingredients

      missing_items = needed.values.filter_map do |entry|
        pantry_food = pantry_by_name[entry[:key]]
        in_pantry = pantry_food&.quantity.to_i
        required = entry[:required].ceil
        missing = required - in_pantry
        next unless missing.positive?

        build_item(entry, pantry_food, required, in_pantry, missing)
      end
      missing_items.sort_by { |item| item.name.downcase }
    end
  end

  def total_items_count
    items.size
  end

  def total_cost
    items.sum(&:total_price)
  end

  private

  def aggregate_needed_ingredients
    entries = @user.meal_plan_entries.includes(recipe: { recipe_foods: :food })
    entries.each_with_object({}) do |plan_entry, acc|
      mult = plan_entry.servings_multiplier.to_f
      plan_entry.recipe.recipe_foods.each do |rf|
        key = rf.food.food.to_s.strip.downcase
        acc[key] ||= { key: key, food: rf.food, required: 0.0 }
        acc[key][:required] += rf.quantity.to_f * mult
      end
    end
  end

  def build_item(entry, pantry_food, required, in_pantry, missing)
    source_food = pantry_food || entry[:food]
    unit_price = source_food.price.to_i
    Item.new(
      food_id: source_food.id,
      name: source_food.localized_name(@locale),
      measurement_unit: source_food.localized_measurement_unit(@locale),
      unit_price: unit_price,
      required_quantity: required,
      in_pantry: in_pantry,
      missing_quantity: missing,
      total_price: missing * unit_price
    )
  end
end
