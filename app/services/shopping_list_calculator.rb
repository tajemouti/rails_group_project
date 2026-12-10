require 'csv'

class ShoppingListCalculator
  Item = Struct.new(
    :food_id, :name, :measurement_unit, :unit_price,
    :required_quantity, :in_pantry, :missing_quantity, :total_price,
    keyword_init: true
  )

  attr_reader :user

  def initialize(user)
    @user = user
  end

  def items
    @items ||= aggregate_rows.filter_map do |row|
      required = row.required_quantity.to_i
      pantry = row.pantry_quantity.to_i
      missing = required - pantry
      next unless missing.positive?

      unit_price = row.unit_price.to_i
      Item.new(
        food_id: row.food_id,
        name: row.food_name,
        measurement_unit: row.measurement_unit,
        unit_price: unit_price,
        required_quantity: required,
        in_pantry: pantry,
        missing_quantity: missing,
        total_price: missing * unit_price
      )
    end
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
      default: ['Ingredient', 'Missing Quantity', 'Unit', 'In Pantry', 'Needed', 'Unit Price ($)', 'Total Cost ($)']
    )
    CSV.generate(headers: true) do |csv|
      csv << headers
      items.each do |item|
        csv << [
          item.name,
          item.missing_quantity,
          item.measurement_unit,
          item.in_pantry,
          item.required_quantity,
          item.unit_price,
          item.total_price
        ]
      end
    end
  end

  def to_txt
    lines = ['Recipe Atelier - General Shopping List', '=' * 42, '']
    if items.empty?
      lines << 'Your pantry is fully stocked for all your recipes!'
    else
      items.each do |item|
        lines << format(
          '[ ] %-24<name>s %<qty>d %<unit>s  ($%<cost>d)',
          name: item.name,
          qty: item.missing_quantity,
          unit: item.measurement_unit,
          cost: item.total_price
        )
      end
      lines << ''
      lines << "Total Missing Items: #{total_items_count}"
      lines << "Estimated Total Cost: $#{total_cost}"
    end
    lines.join("\n")
  end

  private

  def aggregate_rows
    RecipeFood
      .joins(:recipe, :food)
      .where(recipes: { user_id: user.id })
      .group('foods.id', 'foods.food', 'foods.measurement_unit', 'foods.price', 'foods.quantity')
      .order(Arel.sql('LOWER(foods.food) ASC'))
      .select(
        'foods.id AS food_id',
        'foods.food AS food_name',
        'foods.measurement_unit AS measurement_unit',
        'foods.price AS unit_price',
        'foods.quantity AS pantry_quantity',
        'SUM(recipe_foods.quantity) AS required_quantity'
      )
  end
end
