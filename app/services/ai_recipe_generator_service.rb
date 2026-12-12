require 'json'
require 'net/http'
require 'uri'

class AiRecipeGeneratorService
  GEMINI_BASE_URL = 'https://generativelanguage.googleapis.com/v1beta/models'.freeze
  SUPPORTED_LOCALES = %i[en fr ar].freeze
  OPEN_TIMEOUT = 5
  READ_TIMEOUT = 22

  def initialize(prompt:, user: nil, locale: :en, photo_fetcher: RecipePhotoFetcher, **options)
    @prompt = prompt.to_s.strip
    @user = user
    normalized = locale.to_s.downcase.to_sym
    @locale = SUPPORTED_LOCALES.include?(normalized) ? normalized : :en
    @avoid_title = options[:avoid_title].to_s.strip
    @variation = options[:variation].to_i
    @exclude_photo = options[:exclude_photo].to_s.strip
    @photo_fetcher = photo_fetcher
  end

  def call
    raw, source = fetch_recipe_payload
    normalized = normalize_recipe(raw, source: source)
    photo = @photo_fetcher.new(normalized[:image_search_query], exclude_urls: [@exclude_photo].reject(&:blank?)).call
    normalized.merge(
      image_url: photo[:image_url],
      photo_alternatives: photo[:alternatives],
      estimated_cost: normalized[:ingredients].sum { |i| i[:price] * i[:quantity] }
    )
  end

  private

  def fetch_recipe_payload
    api_key = ENV.fetch('GEMINI_API_KEY', '').strip
    return [fallback_recipe, 'engine'] if api_key.empty?

    payload = request_gemini(api_key)
    return [payload, 'ai'] if valid_payload?(payload)

    [fallback_recipe, 'engine']
  rescue StandardError
    [fallback_recipe, 'engine']
  end

  def request_gemini(api_key)
    model = ENV.fetch('GEMINI_MODEL', 'gemini-2.5-flash')
    uri = URI("#{GEMINI_BASE_URL}/#{model}:generateContent")

    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = true
    http.open_timeout = OPEN_TIMEOUT
    http.read_timeout = READ_TIMEOUT

    request = Net::HTTP::Post.new(uri)
    request['Content-Type'] = 'application/json'
    request['x-goog-api-key'] = api_key
    request.body = gemini_body.to_json

    response = http.request(request)
    return nil unless response.is_a?(Net::HTTPSuccess)

    text = JSON.parse(response.body).dig('candidates', 0, 'content', 'parts', 0, 'text')
    return nil if text.blank?

    JSON.parse(text.gsub(/\A```json\s*|\s*```\z/, '').strip)
  end

  def gemini_body
    {
      contents: [{ parts: [{ text: build_prompt }] }],
      generationConfig: { temperature: @variation.positive? ? 0.95 : 0.7, responseMimeType: 'application/json' }
    }
  end

  def build_prompt
    pantry = @user ? @user.foods.where('quantity > 0').limit(15).pluck(:food).join(', ') : ''
    avoid_line = @avoid_title.present? ? "IMPORTANT: Do NOT repeat '#{@avoid_title}'; invent a distinct dish." : nil
    pantry_line = pantry.present? ? "User pantry items available: #{pantry}" : nil

    [
      'You are an executive Sous-Chef for "Recipe Atelier".',
      'Create ONE complete recipe translated simultaneously into English (en), French (fr), and Arabic (ar).',
      'Respond ONLY with valid JSON (no markdown fences) matching this exact schema:',
      '{"cuisine":"Mediterranean|Moroccan|Italian|French|Japanese|Levantine","difficulty":"Easy|Medium|Chef",' \
      '"preparation_time":15,"cooking_time":30,"servings":4,"image_search_query":"3-4 word English dish photo query",' \
      '"translations":{"en":{"name":"string","description":"2 sentences","steps":["step 1","step 2"]},' \
      '"fr":{"name":"string","description":"2 sentences","steps":["étape 1","étape 2"]},' \
      '"ar":{"name":"string","description":"جملتان","steps":["الخطوة 1","الخطوة 2"]}},' \
      '"ingredients":[{"name":"English name","measurement_unit":"g|kg|ml|l|pcs|tbsp|tsp|cups|cloves|bunch",' \
      '"price":3,"quantity":2,"translations":{"en":{"name":"...","measurement_unit":"..."},' \
      '"fr":{"name":"...","measurement_unit":"..."},"ar":{"name":"...","measurement_unit":"..."}}}]}',
      'Provide 5-7 realistic ingredients with positive integer price in Moroccan Dirhams ' \
      '(MAD/DH: herbs 2-3, garlic 1/clove, produce 2-8, chicken 18-45, beef/lamb 28-100) and quantity (1-10).',
      "User request: #{@prompt.presence || 'Seasonal Mediterranean dinner'}",
      avoid_line,
      pantry_line
    ].compact.join("\n")
  end

  def valid_payload?(data)
    data.is_a?(Hash) && data['translations'].is_a?(Hash) && data['ingredients'].is_a?(Array)
  end

  def normalize_recipe(data, source:)
    translations = normalize_translations(data['translations'], data)
    active = translations[@locale.to_s] || translations['en']
    en = translations['en'] || active

    {
      source: source,
      name: active['name'],
      base_name: en['name'],
      description: active['description'],
      base_description: en['description'],
      steps: active['steps'],
      base_steps: en['steps'],
      step_list: active['steps'].split(/\r?\n+/).reject(&:blank?),
      cuisine: Recipe::CUISINES.include?(data['cuisine']) ? data['cuisine'] : 'Mediterranean',
      difficulty: Recipe::DIFFICULTIES.include?(data['difficulty']) ? data['difficulty'] : 'Medium',
      preparation_time: [data['preparation_time'].to_i, 5].max,
      cooking_time: [data['cooking_time'].to_i, 0].max,
      servings: data['servings'].to_i.clamp(1, 24),
      image_search_query: data['image_search_query'].presence || en['name'],
      translations: translations,
      ingredients: normalize_ingredients(data['ingredients'])
    }
  end

  def normalize_translations(raw_map, fallback_root)
    map = raw_map.is_a?(Hash) ? raw_map : {}
    SUPPORTED_LOCALES.each_with_object({}) do |loc, acc|
      entry = map[loc.to_s].is_a?(Hash) ? map[loc.to_s] : fallback_root
      steps = normalize_steps(entry['steps'])
      acc[loc.to_s] = {
        'name' => entry['name'].to_s.strip.presence || 'Chef Special',
        'description' => entry['description'].to_s.strip.presence || 'Freshly prepared dish.',
        'steps' => steps.join("\n")
      }
    end
  end

  def normalize_steps(raw_steps)
    list = raw_steps.is_a?(Array) ? raw_steps : raw_steps.to_s.split(/\r?\n+/)
    list.map(&:to_s).map(&:strip).reject(&:blank?)
  end

  def normalize_ingredients(raw_items)
    Array(raw_items).first(10).filter_map do |item|
      base_name = item['name'].to_s.strip
      next if base_name.blank?

      unit = Food::MEASUREMENT_UNITS.include?(item['measurement_unit'].to_s) ? item['measurement_unit'].to_s : 'pcs'
      trans = item['translations'].is_a?(Hash) ? item['translations'].deep_stringify_keys : {}
      display_name = trans.dig(@locale.to_s, 'name').presence || base_name
      display_unit = trans.dig(@locale.to_s, 'measurement_unit').presence || unit

      calibrated_price = MoroccanPriceCalibrator.calibrate(name: base_name, unit: unit, raw_price: item['price'])

      {
        name: base_name, display_name: display_name, measurement_unit: unit, display_unit: display_unit,
        price: calibrated_price, quantity: [item['quantity'].to_i, 1].max, translations: trans
      }
    end
  end

  def fallback_recipe
    RecipeDraftFallback.build(prompt: @prompt, locale: @locale, variation: @variation, avoid_title: @avoid_title)
  end
end
