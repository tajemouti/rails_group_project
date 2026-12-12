require 'json'
require 'net/http'
require 'uri'

class AiSousChefChatService
  GEMINI_BASE_URL = 'https://generativelanguage.googleapis.com/v1beta/models'.freeze
  OPEN_TIMEOUT = 6
  READ_TIMEOUT = 20
  MAX_HISTORY = 10

  LOCALE_LANGUAGES = { en: 'English', fr: 'French', ar: 'Arabic' }.freeze

  def initialize(message:, history: [], user: nil, recipe: nil, locale: :en)
    @message = message.to_s.strip
    @history = normalize_history(history)
    @user = user
    @recipe = recipe
    normalized = locale.to_s.downcase.to_sym
    @locale = LOCALE_LANGUAGES.key?(normalized) ? normalized : :en
  end

  def call
    api_key = ENV.fetch('GEMINI_API_KEY', '').strip
    return unavailable_response(reason: :unconfigured) if api_key.empty?

    reply = request_gemini(api_key)
    return { reply: reply, source: 'ai', locale: @locale.to_s } if reply.present?

    unavailable_response(reason: :unreachable)
  rescue StandardError => e
    Rails.logger.warn("[AiSousChefChatService] Gemini request failed: #{e.class}: #{e.message}")
    unavailable_response(reason: :unreachable)
  end

  private

  def normalize_history(raw)
    Array(raw).last(MAX_HISTORY).filter_map do |turn|
      role = turn[:role] || turn['role']
      content = (turn[:content] || turn['content']).to_s.strip
      next if content.blank?

      { role: role.to_s == 'assistant' ? 'model' : 'user', content: content.slice(0, 1200) }
    end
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
    unless response.is_a?(Net::HTTPSuccess)
      Rails.logger.warn("[AiSousChefChatService] Gemini HTTP #{response.code}: #{response.body.to_s.slice(0, 200)}")
      return nil
    end

    JSON.parse(response.body).dig('candidates', 0, 'content', 'parts', 0, 'text').to_s.strip
  end

  def gemini_body
    contents = @history.map { |t| { role: t[:role], parts: [{ text: t[:content] }] } }
    contents << { role: 'user', parts: [{ text: @message }] }

    {
      systemInstruction: { parts: [{ text: system_instruction }] },
      contents: contents,
      generationConfig: {
        temperature: 0.65,
        maxOutputTokens: 700
      }
    }
  end

  def system_instruction
    language = LOCALE_LANGUAGES.fetch(@locale, 'English')
    parts = [
      'You are the conversational AI Sous-Chef for "Recipe Atelier", a warm, knowledgeable culinary assistant.',
      "Always respond naturally and fluently in #{language}.",
      'Answer the exact question directly with concise, practical culinary advice (use short bullets when helpful).',
      'Never invent an unrelated random recipe when the user asks a specific question.',
      pantry_context,
      recipe_context
    ].compact
    parts.join("\n")
  end

  def pantry_context
    return nil if @user.blank?

    items = @user.foods.where('quantity > 0').limit(20).pluck(:food, :quantity, :measurement_unit)
    return nil if items.empty?

    list = items.map { |name, qty, unit| "#{name} (#{qty} #{unit})" }.join(', ')
    "User's current pantry stock: #{list}."
  end

  def recipe_context
    return nil if @recipe.blank?

    "Current recipe in view: #{@recipe.localized_name(@locale)} (#{@recipe.cuisine}, #{@recipe.difficulty})."
  end

  def unavailable_response(reason:)
    key = reason == :unconfigured ? 'ai_sous_chef.chat_unconfigured' : 'ai_sous_chef.chat_unreachable'
    {
      reply: I18n.t(key, locale: @locale),
      source: 'status',
      locale: @locale.to_s
    }
  end
end
