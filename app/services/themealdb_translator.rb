require 'json'
require 'net/http'
require 'uri'

class ThemealdbTranslator
  def self.translate_meal(parsed)
    new.translate_meal(parsed)
  end

  def self.translate_query_to_english(query, locale)
    new.translate_query_to_english(query, locale)
  end

  def translate_meal(parsed)
    translate_with_gemini(parsed) || translate_with_google_fallback(parsed)
  end

  def translate_query_to_english(query, locale)
    cleaned = query.to_s.strip
    return cleaned if cleaned.blank? || (locale.to_s == 'en' && cleaned.ascii_only?)

    if GeminiClient.configured?
      prompt = "Translate this dish or ingredient search keyword to 1-3 English words only: #{cleaned}"
      res = GeminiClient.generate_text(
        contents: [{ role: 'user', parts: [{ text: prompt }] }],
        temperature: 0.1, max_output_tokens: 30, json_mode: false
      )
      return res.gsub(/["'.\n]/, '').strip if res.present?
    end

    translate_via_google(cleaned, 'en', source: 'auto')
  end

  private

  def translate_with_gemini(parsed)
    return nil unless GeminiClient.configured?

    text = GeminiClient.generate_text(
      contents: [{ role: 'user', parts: [{ text: build_gemini_prompt(parsed) }] }],
      temperature: 0.2, max_output_tokens: 2200, json_mode: true
    )
    return nil if text.blank?

    data = JSON.parse(text.gsub(/\A```(?:json)?\s*|\s*```\z/, '').strip)
    build_from_gemini(parsed, data)
  rescue StandardError => e
    Rails.logger.error("[TheMealDB Import] Gemini translation failed for #{parsed[:name]}: #{e.class}: #{e.message}")
    nil
  end

  def build_gemini_prompt(parsed)
    payload = {
      name: parsed[:name], description: parsed[:description], steps: parsed[:steps],
      cuisine: parsed[:cuisine], ingredients: parsed[:ingredients].map { |i| i[:name] }
    }
    <<~PROMPT
      Translate this English recipe into natural French (fr) and Arabic (ar).
      Respond ONLY with valid JSON (no markdown fences):
      {
        "fr": { "name": "...", "description": "...", "steps": "...", "cuisine": "...", "ingredients": ["..."] },
        "ar": { "name": "...", "description": "...", "steps": "...", "cuisine": "...", "ingredients": ["..."] }
      }
      Keep "ingredients" array in the exact same order and length as input.
      Input: #{payload.to_json}
    PROMPT
  end

  def build_from_gemini(parsed, data)
    fr = data['fr']
    ar = data['ar']
    return nil unless fr.is_a?(Hash) && ar.is_a?(Hash) && fr['name'].present? && ar['name'].present?

    en_entry = { 'name' => parsed[:name], 'description' => parsed[:description], 'steps' => parsed[:steps] }
    {
      recipe_translations: {
        'en' => en_entry,
        'fr' => extract_locale_hash(fr, parsed),
        'ar' => extract_locale_hash(ar, parsed)
      },
      ingredient_translations: map_ingredients(parsed[:ingredients], Array(fr['ingredients']), Array(ar['ingredients']))
    }
  end

  def extract_locale_hash(src, parsed)
    {
      'name' => src['name'].to_s.strip.presence || parsed[:name],
      'description' => src['description'].to_s.strip.presence || parsed[:description],
      'steps' => src['steps'].to_s.strip.presence || parsed[:steps]
    }
  end

  def translate_with_google_fallback(parsed)
    en_entry = { 'name' => parsed[:name], 'description' => parsed[:description], 'steps' => parsed[:steps] }
    fr_entry, fr_ings = translate_bundle_google(parsed, 'fr')
    ar_entry, ar_ings = translate_bundle_google(parsed, 'ar')

    {
      recipe_translations: { 'en' => en_entry, 'fr' => fr_entry, 'ar' => ar_entry },
      ingredient_translations: map_ingredients(parsed[:ingredients], fr_ings, ar_ings)
    }
  end

  def map_ingredients(ingredients, fr_names, ar_names)
    ingredients.each_with_index.with_object({}) do |(ing, idx), acc|
      fr_unit = Food.translate_unit(ing[:measurement_unit], :fr)
      ar_unit = Food.translate_unit(ing[:measurement_unit], :ar)
      acc[ing[:name]] = {
        'en' => { 'name' => ing[:name], 'measurement_unit' => ing[:measurement_unit] },
        'fr' => { 'name' => fr_names[idx].to_s.strip.presence || ing[:name], 'measurement_unit' => fr_unit },
        'ar' => { 'name' => ar_names[idx].to_s.strip.presence || ing[:name], 'measurement_unit' => ar_unit }
      }
    end
  end

  def translate_bundle_google(parsed, lang)
    ing_names = parsed[:ingredients].map { |i| i[:name] }
    joined_meta = ([parsed[:name], parsed[:description]] + ing_names).join("\n")
    translated_meta = translate_via_google(joined_meta, lang).split("\n")
    entry = {
      'name' => translated_meta[0].presence || parsed[:name],
      'description' => translated_meta[1].presence || parsed[:description],
      'steps' => translate_via_google(parsed[:steps], lang)
    }
    [entry, translated_meta.drop(2)]
  end

  def translate_via_google(text, lang, source: 'en')
    return text if text.blank?

    uri = URI(
      "https://translate.googleapis.com/translate_a/single?client=gtx&sl=#{source}&tl=#{lang}&dt=t" \
      "&q=#{URI.encode_www_form_component(text.slice(0, 1800))}"
    )
    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = true
    http.open_timeout = 5
    http.read_timeout = 10
    res = http.request(Net::HTTP::Get.new(uri))
    return text unless res.is_a?(Net::HTTPSuccess)

    Array(JSON.parse(res.body)[0]).map { |seg| seg[0] }.join.presence || text
  rescue StandardError => e
    Rails.logger.error("[TheMealDB Import] Google fallback failed (#{lang}): #{e.message}")
    text
  end
end
