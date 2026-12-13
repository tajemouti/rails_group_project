class RecipeCookService
  def initialize(user:, recipe:, servings_multiplier: 1.0)
    @user = user
    @recipe = recipe
    parsed = servings_multiplier.to_f
    @multiplier = parsed.positive? ? parsed.clamp(0.25, 12.0) : 1.0
  end

  def call
    updated_count = 0
    foods = @user.foods.to_a
    foods_by_name = foods.index_by { |f| f.food.to_s.strip.downcase }
    foods_by_id = foods.index_by(&:id)

    ActiveRecord::Base.transaction do
      @recipe.recipe_foods.includes(:food).each do |rf|
        pantry_food = (rf.food_id && foods_by_id[rf.food_id]) || foods_by_name[rf.normalized_name]
        next unless pantry_food

        deduction = (rf.quantity.to_f * @multiplier).ceil
        new_qty = [pantry_food.quantity.to_i - deduction, 0].max
        next if new_qty == pantry_food.quantity.to_i

        pantry_food.update!(quantity: new_qty)
        updated_count += 1
      end
    end

    updated_count
  end
end
