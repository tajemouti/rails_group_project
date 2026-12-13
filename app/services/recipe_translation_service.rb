require 'json'

class RecipeTranslationService
  LOCALES = %w[en fr ar].freeze

  def initialize(recipe:, source_locale: I18n.locale)
    @recipe = recipe
    @source_locale = LOCALES.include?(source_locale.to_s) ? source_locale.to_s : 'en'
  end

  def call
    payload = fetch_ai_translations
    apply_recipe_translations!(payload)
    apply_ingredient_translations!(payload)
  rescue StandardError => e
    Rails.logger.warn("[RecipeTranslationService] Fallback applied: #{e.message}")
    apply_fallback_translations!
  end

  private

  def fetch_ai_translations
    return nil unless GeminiClient.configured?

    text = GeminiClient.generate_text(
      contents: [{ role: 'user', parts: [{ text: build_prompt }] }],
      temperature: 0.3,
      max_output_tokens: 1800,
      json_mode: true
    )
    return nil if text.blank?

    JSON.parse(text.gsub(/\A```json\s*|\s*```\z/, '').strip)
  rescue JSON::ParserError
    nil
  end

  def build_prompt
    ing_list = @recipe.recipe_foods.map { |rf| { id: rf.id, name: rf.base_name, unit: rf.base_unit } }
    input = {
      name: @recipe.name,
      description: @recipe.description,
      steps: @recipe.steps.to_s,
      cuisine: @recipe.cuisine,
      ingredients: ing_list
    }
    <<~PROMPT
      Translate this recipe into English (en), French (fr), and Arabic (ar).
      Return ONLY valid JSON with this exact schema:
      {
        "recipe": {
          "en": { "name": "...", "description": "...", "steps": "...", "cuisine": "..." },
          "fr": { "name": "...", "description": "...", "steps": "...", "cuisine": "..." },
          "ar": { "name": "...", "description": "...", "steps": "...", "cuisine": "..." }
        },
        "ingredients": {
          "<id>": { "en": "...", "fr": "...", "ar": "..." }
        }
      }
      Input JSON: #{input.to_json}
    PROMPT
  end

  def apply_recipe_translations!(payload)
    trans = (@recipe.translations || {}).deep_stringify_keys
    ai_map = extract_hash(payload, 'recipe')

    LOCALES.each do |loc|
      trans[loc] = merge_recipe_locale(extract_hash(ai_map, loc), trans[loc] || {})
    end
    @recipe.update_column(:translations, trans)
  end

  def merge_recipe_locale(ai_entry, existing)
    defaults = {
      'name' => @recipe.name, 'description' => @recipe.description,
      'steps' => @recipe.steps.to_s, 'cuisine' => @recipe.cuisine
    }
    defaults.to_h { |k, fallback| [k, ai_entry[k].presence || existing[k].presence || fallback] }
  end

  def apply_ingredient_translations!(payload)
    ing_map = extract_hash(payload, 'ingredients')
    @recipe.recipe_foods.each do |rf|
      names = extract_hash(ing_map, rf.id.to_s)
      trans = LOCALES.to_h do |loc|
        [loc, {
          'name' => names[loc].presence || rf.translations.dig(loc, 'name').presence || rf.base_name,
          'measurement_unit' => Food.translate_unit(rf.base_unit, loc)
        }]
      end
      rf.update_column(:translations, trans)
    end
  end

  def extract_hash(container, key)
    container.is_a?(Hash) && container[key].is_a?(Hash) ? container[key] : {}
  end

  def apply_fallback_translations!
    apply_recipe_translations!(nil)
    apply_ingredient_translations!(nil)
  end
end
