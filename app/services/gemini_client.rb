require 'json'
require 'net/http'
require 'uri'

class GeminiClient
  DEFAULT_MODEL = 'gemini-3.5-flash-lite'.freeze
  BASE_URL = 'https://generativelanguage.googleapis.com/v1beta/models'.freeze
  OPEN_TIMEOUT = 8
  READ_TIMEOUT = 28

  def self.model
    ENV.fetch('GEMINI_MODEL', DEFAULT_MODEL).to_s.strip.presence || DEFAULT_MODEL
  end

  def self.endpoint
    "#{BASE_URL}/#{model}:generateContent"
  end

  def self.configured?
    api_key.present?
  end

  def self.api_key
    ENV.fetch('GEMINI_API_KEY', '').strip
  end

  def self.generate_text(
    contents:,
    system_instruction: nil,
    temperature: 0.65,
    max_output_tokens: 1600,
    json_mode: false
  )
    key = api_key
    return nil if key.empty?

    body = build_body(
      contents: contents,
      system_instruction: system_instruction,
      temperature: temperature,
      max_output_tokens: max_output_tokens,
      json_mode: json_mode
    )

    response = post_request(key, body)
    unless response.is_a?(Net::HTTPSuccess)
      log_failure(response.code, response.body)
      return nil
    end

    extract_text(response.body)
  rescue StandardError => e
    log_failure('exception', "#{e.class}: #{e.message}")
    nil
  end

  def self.build_body(contents:, system_instruction:, temperature:, max_output_tokens:, json_mode:)
    gen_config = {
      temperature: temperature,
      maxOutputTokens: max_output_tokens
    }
    gen_config[:responseMimeType] = 'application/json' if json_mode

    payload = { contents: contents, generationConfig: gen_config }
    payload[:systemInstruction] = { parts: [{ text: system_instruction }] } if system_instruction.present?
    payload
  end

  def self.post_request(key, body)
    uri = URI(endpoint)
    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = true
    http.open_timeout = OPEN_TIMEOUT
    http.read_timeout = READ_TIMEOUT

    request = Net::HTTP::Post.new(uri)
    request['Content-Type'] = 'application/json'
    request['x-goog-api-key'] = key
    request.body = body.to_json
    http.request(request)
  end

  def self.extract_text(raw_body)
    parts = JSON.parse(raw_body).dig('candidates', 0, 'content', 'parts')
    return nil unless parts.is_a?(Array)

    text = pick_text_part(parts)
    log_failure('empty_text', raw_body) if text.blank?
    text.presence
  end

  def self.pick_text_part(parts)
    part = parts.reverse.find { |p| p['text'].present? && !p['thought'] } ||
           parts.find { |p| p['text'].present? }
    part&.dig('text').to_s.strip
  end

  def self.log_failure(code, body)
    Rails.logger.error("[AI Sous-Chef] model=#{model} status=#{code} body=#{body.to_s.truncate(300)}")
  end
end
