require 'json'
require 'net/http'
require 'uri'

class AiSousChefService
  GEMINI_BASE_URL = 'https://generativelanguage.googleapis.com/v1beta/models'.freeze
  OPEN_TIMEOUT = 5
  READ_TIMEOUT = 15

  LOCALE_LANGUAGES = { en: 'English', fr: 'French', ar: 'Arabic' }.freeze

  def initialize(user: nil, recipe: nil, locale: :en, focus: nil)
    @user = user
    @recipe = recipe
    normalized = locale.to_s.downcase.to_sym
    @locale = LOCALE_LANGUAGES.key?(normalized) ? normalized : :en
    @focus = focus.to_s.strip
  end

  def call
    api_key = ENV.fetch('GEMINI_API_KEY', '').strip
    return fallback_guidance if api_key.empty?

    ai_payload = request_gemini(api_key)
    return normalize_response(ai_payload, source: 'ai') if valid_payload?(ai_payload)

    fallback_guidance
  rescue StandardError
    fallback_guidance
  end

  private

  def fallback_guidance
    CulinaryFallbackEngine.new(user: @user, recipe: @recipe, locale: @locale).call
  end

  def request_gemini(api_key)
    model = ENV.fetch('GEMINI_MODEL', GeminiClient::DEFAULT_MODEL)
    uri = URI("#{GEMINI_BASE_URL}/#{model}:generateContent")

    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = true
    http.open_timeout = OPEN_TIMEOUT
    http.read_timeout = READ_TIMEOUT

    request = Net::HTTP::Post.new(uri)
    request['Content-Type'] = 'application/json'
    request['x-goog-api-key'] = api_key
    request.body = gemini_request_body.to_json

    response = http.request(request)
    return nil unless response.is_a?(Net::HTTPSuccess)

    text = JSON.parse(response.body).dig('candidates', 0, 'content', 'parts', 0, 'text')
    return nil if text.blank?

    JSON.parse(text.gsub(/\A```json\s*|\s*```\z/, '').strip)
  end

  def gemini_request_body
    {
      contents: [{ parts: [{ text: build_prompt }] }],
      generationConfig: {
        temperature: 0.6,
        responseMimeType: 'application/json'
      }
    }
  end

  def build_prompt
    language = LOCALE_LANGUAGES.fetch(@locale, 'English')
    <<~PROMPT
      You are an executive Mediterranean & world-cuisine Sous-Chef for "Recipe Atelier".
      Respond ONLY with valid JSON (no markdown fences) in #{language} using this exact schema:
      {
        "suggestedDish": { "name": "string", "prepTime": "string (e.g. 25 min)", "description": "string" },
        "smartSubstitutions": [
          { "original": "string", "substitute": "string", "note": "string" }
        ],
        "chefTips": ["string", "string", "string"],
        "missingEssentials": ["string", "string", "string"]
      }
      Provide 2-3 smartSubstitutions, 3 concrete chefTips, and 3-4 missingEssentials.
      Context: #{context_summary}
    PROMPT
  end

  def context_summary
    parts = [recipe_context, pantry_context, focus_context].compact
    parts.empty? ? 'General Mediterranean home kitchen pantry.' : parts.join(' ')
  end

  def recipe_context
    return nil if @recipe.blank?

    items = @recipe.recipe_foods.includes(:food).map do |rf|
      "#{rf.food.food} (#{rf.quantity} #{rf.food.measurement_unit})"
    end
    "Focused Recipe: #{@recipe.name} (#{@recipe.cuisine}, #{@recipe.difficulty}). Ingredients: #{items.join(', ')}."
  end

  def pantry_context
    return nil if @user.blank?

    items = @user.foods.alphabetical.limit(20).map { |f| "#{f.food} (#{f.quantity} #{f.measurement_unit})" }
    items.empty? ? nil : "User Pantry: #{items.join(', ')}."
  end

  def focus_context
    @focus.present? ? "Chef Request: #{@focus}" : nil
  end

  def valid_payload?(data)
    data.is_a?(Hash) &&
      data['suggestedDish'].is_a?(Hash) &&
      data['smartSubstitutions'].is_a?(Array) &&
      data['chefTips'].is_a?(Array) &&
      data['missingEssentials'].is_a?(Array)
  end

  def normalize_response(data, source:)
    {
      source: source,
      suggestedDish: {
        name: data.dig('suggestedDish', 'name').to_s,
        prepTime: data.dig('suggestedDish', 'prepTime').to_s,
        description: data.dig('suggestedDish', 'description').to_s
      },
      smartSubstitutions: Array(data['smartSubstitutions']).first(3).map do |sub|
        { original: sub['original'].to_s, substitute: sub['substitute'].to_s, note: sub['note'].to_s }
      end,
      chefTips: Array(data['chefTips']).first(3).map(&:to_s),
      missingEssentials: Array(data['missingEssentials']).first(4).map(&:to_s)
    }
  end
end
