require 'json'
require 'net/http'
require 'uri'

class AiRecipeGeneratorService
  GEMINI_BASE_URL = 'https://generativelanguage.googleapis.com/v1beta/models'.freeze
  LOCALE_LANGUAGES = { en: 'English', fr: 'French', ar: 'Arabic' }.freeze
  OPEN_TIMEOUT = 5
  READ_TIMEOUT = 20

  def initialize(prompt:, user: nil, locale: :en, photo_fetcher: RecipePhotoFetcher)
    @prompt = prompt.to_s.strip
    @user = user
    normalized = locale.to_s.downcase.to_sym
    @locale = LOCALE_LANGUAGES.key?(normalized) ? normalized : :en
    @photo_fetcher = photo_fetcher
  end

  def call
    raw, source = fetch_recipe_payload
    normalized = normalize_recipe(raw, source: source)
    photo = @photo_fetcher.new(normalized[:image_search_query]).call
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
      generationConfig: { temperature: 0.7, responseMimeType: 'application/json' }
    }
  end

  def build_prompt
    language = LOCALE_LANGUAGES.fetch(@locale, 'English')
    pantry = @user ? @user.foods.where('quantity > 0').limit(15).pluck(:food).join(', ') : ''
    pantry_line = pantry.present? ? "User pantry items available: #{pantry}" : nil

    [
      'You are an executive Sous-Chef for "Recipe Atelier".',
      "Create ONE complete, realistic, delicious recipe in #{language} matching the user's request.",
      'Respond ONLY with valid JSON (no markdown fences) matching this exact schema:',
      '{"name":"string","cuisine":"one of: Mediterranean, Moroccan, Italian, French, Japanese, Levantine",' \
      '"difficulty":"Easy|Medium|Chef","description":"2-sentence summary","steps":["step 1","step 2"],' \
      '"preparation_time":15,"cooking_time":30,"servings":4,"image_search_query":"3-4 word English food query",' \
      '"ingredients":[{"name":"string","measurement_unit":"g|kg|ml|l|pcs|tbsp|tsp|cups|cloves|bunch",' \
      '"price":3,"quantity":2}]}',
      'Provide 5-7 realistic ingredients with positive integer price (1-15) and quantity (1-10).',
      "User request: #{@prompt.presence || 'Seasonal Mediterranean dinner'}",
      pantry_line
    ].compact.join("\n")
  end

  def valid_payload?(data)
    data.is_a?(Hash) && data['name'].present? && data['description'].present? && data['ingredients'].is_a?(Array)
  end

  def normalize_recipe(data, source:)
    cuisine = Recipe::CUISINES.include?(data['cuisine']) ? data['cuisine'] : 'Mediterranean'
    difficulty = Recipe::DIFFICULTIES.include?(data['difficulty']) ? data['difficulty'] : 'Medium'
    steps = normalize_steps(data['steps'])

    {
      source: source,
      name: data['name'].to_s.strip,
      cuisine: cuisine,
      difficulty: difficulty,
      description: data['description'].to_s.strip,
      steps: steps.join("\n"),
      step_list: steps,
      preparation_time: [data['preparation_time'].to_i, 5].max,
      cooking_time: [data['cooking_time'].to_i, 0].max,
      servings: data['servings'].to_i.clamp(1, 24),
      image_search_query: data['image_search_query'].presence || data['name'].to_s,
      ingredients: normalize_ingredients(data['ingredients'])
    }
  end

  def normalize_steps(raw_steps)
    list = raw_steps.is_a?(Array) ? raw_steps : raw_steps.to_s.split(/\r?\n+/)
    list.map(&:to_s).map(&:strip).reject(&:blank?)
  end

  def normalize_ingredients(raw_items)
    Array(raw_items).first(10).filter_map do |item|
      name = item['name'].to_s.strip
      next if name.blank?

      unit = item['measurement_unit'].to_s.strip
      unit = 'pcs' unless Food::MEASUREMENT_UNITS.include?(unit)
      {
        name: name,
        measurement_unit: unit,
        price: [item['price'].to_i, 1].max,
        quantity: [item['quantity'].to_i, 1].max
      }
    end
  end

  def fallback_recipe
    RecipeDraftFallback.build(prompt: @prompt, locale: @locale)
  end
end
