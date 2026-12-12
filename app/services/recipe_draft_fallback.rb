require 'yaml'

module RecipeDraftFallback
  CONFIG_PATH = Rails.root.join('config/recipe_draft_fallbacks.yml')
  DEFAULT_SUBJECTS = {
    'en' => 'Mediterranean Dish',
    'fr' => 'Plat Méditerranéen',
    'ar' => 'طبق متوسطي'
  }.freeze

  def self.data
    @data ||= YAML.safe_load_file(CONFIG_PATH)
  end

  def self.build(prompt:, locale:, variation: 0, avoid_title: nil)
    tpl = pick_variation(prompt, locale.to_s, variation, avoid_title)
    {
      'cuisine' => tpl['cuisine'], 'difficulty' => tpl['difficulty'],
      'preparation_time' => tpl['prep'], 'cooking_time' => tpl['cook'], 'servings' => tpl['servings'],
      'image_search_query' => prompt.presence || tpl['query'],
      'translations' => build_translations(tpl, prompt),
      'ingredients' => data['ingredients']
    }
  end

  def self.pick_variation(prompt, locale, variation, avoid_title)
    list = data['variations']
    idx = variation.to_i % list.length
    tpl = list[idx]
    candidate = format(tpl.dig(locale, 'name') || tpl.dig('en', 'name'), prompt.presence || DEFAULT_SUBJECTS[locale])
    return list[(idx + 1) % list.length] if avoid_title.present? && candidate.casecmp?(avoid_title.to_s)

    tpl
  end

  def self.build_translations(tpl, prompt)
    %w[en fr ar].each_with_object({}) do |loc, hash|
      subject = prompt.presence || DEFAULT_SUBJECTS[loc]
      entry = tpl[loc]
      hash[loc] = {
        'name' => format(entry['name'], subject),
        'description' => format(entry['description'], subject),
        'steps' => entry['steps']
      }
    end
  end
end
