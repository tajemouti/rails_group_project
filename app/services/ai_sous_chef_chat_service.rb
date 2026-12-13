class AiSousChefChatService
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
    return unavailable_response(reason: :unconfigured) unless GeminiClient.configured?

    reply = GeminiClient.generate_text(
      contents: build_contents,
      system_instruction: system_instruction,
      temperature: 0.65,
      max_output_tokens: 1400,
      json_mode: false
    )
    return { reply: reply, source: 'ai', locale: @locale.to_s } if reply.present?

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

  def build_contents
    turns = @history.map { |t| { role: t[:role], parts: [{ text: t[:content] }] } }
    turns << { role: 'user', parts: [{ text: @message }] }
    turns
  end

  def system_instruction
    language = LOCALE_LANGUAGES.fetch(@locale, 'English')
    [
      'You are the conversational AI Sous-Chef for "Recipe Atelier", a warm, knowledgeable culinary assistant.',
      "Always respond naturally and fluently in #{language}.",
      user_name_instruction,
      'Answer the exact question directly with concise, practical culinary advice (use short bullets when helpful).',
      'Never invent an unrelated random recipe when the user asks a specific question.',
      pantry_context,
      recipe_context
    ].compact.join("\n")
  end

  def user_name_instruction
    return nil if @user.blank? || @user.demo_sandbox?

    first_name = @user.name.to_s.strip.split.first
    return nil if first_name.blank? || @user.name.to_s.strip.downcase == 'chef demo'

    "The user's name is #{first_name}. Address them warmly by name when natural."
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
