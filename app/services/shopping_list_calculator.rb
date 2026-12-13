require 'csv'

class ShoppingListCalculator
  Item = Struct.new(
    :food_id, :base_name, :base_unit, :name, :measurement_unit, :unit_price,
    :required_quantity, :in_pantry, :missing_quantity, :total_price, :translations,
    keyword_init: true
  )

  attr_reader :user, :locale

  def self.build_item(recipe_food:, pantry_food:, required:, in_pantry:, locale:)
    missing = required - in_pantry
    unit_price = pantry_food ? pantry_food.price.to_i : recipe_food.effective_unit_price
    Item.new(
      food_id: pantry_food&.id || recipe_food.food_id || recipe_food.id,
      base_name: pantry_food&.food || recipe_food.base_name,
      base_unit: pantry_food&.measurement_unit || recipe_food.base_unit,
      name: resolve_name(recipe_food, pantry_food, locale),
      measurement_unit: resolve_unit(recipe_food, pantry_food, locale),
      unit_price: unit_price,
      required_quantity: required,
      in_pantry: in_pantry,
      missing_quantity: missing,
      total_price: missing * unit_price,
      translations: resolve_translations(recipe_food, pantry_food)
    )
  end

  def self.resolve_name(recipe_food, pantry_food, locale)
    pantry_food ? pantry_food.localized_name(locale) : recipe_food.display_name(locale)
  end

  def self.resolve_unit(recipe_food, pantry_food, locale)
    pantry_food ? pantry_food.localized_measurement_unit(locale) : recipe_food.display_unit(locale)
  end

  def self.resolve_translations(recipe_food, pantry_food)
    pantry_food&.translations.presence || recipe_food.translations || {}
  end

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

  def to_csv
    headers = I18n.t(
      'shopping.csv_headers',
      default: ['Ingredient', 'Missing Quantity', 'Unit', 'In Pantry', 'Needed', 'Unit Price', 'Total Cost']
    )
    CSV.generate(headers: true) do |csv|
      csv << headers
      items.each do |item|
        csv << [
          item.name, item.missing_quantity, item.measurement_unit,
          item.in_pantry, item.required_quantity, item.unit_price, item.total_price
        ]
      end
    end
  end

  def to_txt
    lines = ["#{I18n.t('app.name')} - #{I18n.t('shopping.title')}", '=' * 42, '']
    if items.empty?
      lines << I18n.t('shopping.empty_title')
    else
      items.each do |item|
        lines << format(
          '[ ] %-24<name>s %<qty>d %<unit>s  (%<cost>d DH)',
          name: item.name, qty: item.missing_quantity, unit: item.measurement_unit, cost: item.total_price
        )
      end
      lines << ''
      lines << "#{I18n.t('shopping.missing_items')}: #{total_items_count}"
      lines << "#{I18n.t('shopping.estimated_total')}: #{total_cost} DH"
    end
    lines.join("\n")
  end

  private

  def compute_items
    pantry_by_name = @user.foods.index_by { |f| f.food.to_s.strip.downcase }
    pantry_by_id = @user.foods.index_by(&:id)
    results = aggregate_recipe_foods.values.filter_map do |entry|
      pantry_food = (entry[:food_id] && pantry_by_id[entry[:food_id]]) || pantry_by_name[entry[:key]]
      in_pantry = pantry_food&.quantity.to_i
      missing = entry[:required] - in_pantry
      next unless missing.positive?

      self.class.build_item(
        recipe_food: entry[:rf], pantry_food: pantry_food, required: entry[:required],
        in_pantry: in_pantry, locale: @locale
      )
    end
    results.sort_by { |item| item.name.downcase }
  end

  def aggregate_recipe_foods
    RecipeFood.joins(:recipe).includes(:food).where(recipes: { user_id: @user.id })
      .each_with_object({}) do |rf, acc|
        key = rf.normalized_name
        next if key.blank?

        acc[key] ||= { key: key, rf: rf, food_id: rf.food_id, required: 0 }
        acc[key][:required] += rf.quantity.to_i
      end
  end
end
