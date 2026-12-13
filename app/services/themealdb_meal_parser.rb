class ThemealdbMealParser
  UNIT_PATTERNS = [
    ['kg', /kg/],
    ['g', /\d+\s*g\b|gram/],
    ['ml', /ml/],
    ['l', /\bl\b|litre|liter/],
    ['tbsp', /tbsp|tblsp|tablespoon/],
    ['tsp', /tsp|teaspoon/],
    ['cups', /cup/],
    ['cloves', /clove/],
    ['bunch', /bunch|sprig|handful/]
  ].freeze

  def self.parse(meal)
    steps = parse_steps(meal['strInstructions'])
    ingredients = parse_ingredients(meal)
    area = meal['strArea'].to_s.strip.presence || 'Mediterranean'
    category = meal['strCategory'].to_s.strip

    {
      external_id: meal['idMeal'].to_s,
      name: meal['strMeal'].to_s.strip,
      cuisine: category == 'Dessert' ? 'Dessert' : normalize_cuisine(area),
      difficulty: estimate_difficulty(steps.size),
      servings: 4,
      preparation_time: [10 + (ingredients.size * 1.5).round, 35].min,
      cooking_time: estimate_cook_time(meal['strInstructions'], steps.size),
      image_url: meal['strMealThumb'].to_s.strip,
      description: build_description(meal['strMeal'], area, category, ingredients),
      steps: steps.join("\n"),
      ingredients: ingredients
    }
  end

  def self.normalize_cuisine(area)
    return 'Levantine' if %w[Egyptian Tunisian Turkish].include?(area)
    return 'Mediterranean' if %w[Greek Spanish].include?(area)

    area
  end

  def self.estimate_difficulty(step_count)
    return 'Chef' if step_count >= 7
    return 'Medium' if step_count >= 4

    'Easy'
  end

  def self.parse_steps(raw)
    lines = raw.to_s.gsub("\r\n", "\n").split(/\n+/)
      .map { |l| l.gsub(/\A(?:STEP\s*\d+[:.\s-]*|\d+[.)]\s*)/i, '').strip }
      .reject { |l| l.length < 12 }
    return lines.first(10) if lines.size >= 2

    raw.to_s.split(/(?<=[.!?])\s+/).map(&:strip).reject { |s| s.length < 12 }.first(8)
  end

  def self.parse_ingredients(meal)
    seen = {}
    (1..20).each do |i|
      name = meal["strIngredient#{i}"].to_s.strip
      next if name.blank? || seen[name.downcase]

      qty, unit = parse_measure(meal["strMeasure#{i}"].to_s.strip)
      seen[name.downcase] = {
        name: name.split.map(&:capitalize).join(' '),
        measurement_unit: unit,
        quantity: qty,
        price: MoroccanPriceCalibrator.calibrate(name: name, unit: unit)
      }
    end
    seen.values.first(12)
  end

  def self.parse_measure(measure)
    m = measure.downcase
    unit = detect_unit(m)
    num = m[/\d+/]&.to_i
    qty = if %w[g ml].include?(unit) || !num&.positive?
            1
          else
            num.clamp(1, 10)
          end
    [qty, unit]
  end

  def self.detect_unit(text)
    found = UNIT_PATTERNS.find { |(_, regex)| text.match?(regex) }
    found ? found.first : 'pcs'
  end

  def self.estimate_cook_time(instructions, step_count)
    mins = instructions.to_s.scan(/(\d+)\s*(?:min|minute)/i).flatten.map(&:to_i).max
    return mins.clamp(5, 120) if mins&.positive?

    (step_count * 6).clamp(15, 60)
  end

  def self.build_description(name, area, category, ingredients)
    highlights = ingredients.first(3).map { |i| i[:name].downcase }.join(', ')
    cat_text = category.present? ? "#{category.downcase} dish" : 'specialty'
    "Authentic #{area} #{cat_text}: #{name}, crafted with #{highlights.presence || 'fresh seasonal ingredients'}."
  end
end
