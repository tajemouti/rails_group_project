require 'net/http'
require 'uri'

class TtsController < ApplicationController
  skip_before_action :authenticate_user!

  SUPPORTED_LANGS = %w[en fr ar].freeze
  MAX_TEXT_LENGTH = 500
  CHUNK_SIZE = 180

  def show
    text = params[:text].to_s.strip
    return head :unprocessable_entity if text.blank? || text.length > MAX_TEXT_LENGTH

    lang = SUPPORTED_LANGS.include?(params[:lang].to_s.downcase) ? params[:lang].to_s.downcase : 'en'
    audio = fetch_tts_audio(text, lang)
    return head :bad_gateway if audio.blank?

    response.headers['Cache-Control'] = 'public, max-age=86400'
    send_data audio, type: 'audio/mpeg', disposition: 'inline'
  end

  private

  def fetch_tts_audio(text, lang)
    chunks = split_chunks(text)
    buffers = chunks.map { |chunk| fetch_chunk(chunk, lang) }
    return nil if buffers.any?(&:blank?)

    buffers.join
  end

  def split_chunks(text)
    words = text.split(/\s+/)
    chunks = []
    current = +''

    words.each do |word|
      if (current.length + word.length + 1) > CHUNK_SIZE && current.present?
        chunks << current.strip
        current = +word
      else
        current << (current.empty? ? word : " #{word}")
      end
    end
    chunks << current.strip if current.present?
    chunks
  end

  def fetch_chunk(chunk, lang)
    encoded = URI.encode_www_form_component(chunk)
    uri = URI("https://translate.google.com/translate_tts?ie=UTF-8&client=tw-ob&tl=#{lang}&q=#{encoded}")
    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = true
    http.open_timeout = 5
    http.read_timeout = 10

    req = Net::HTTP::Get.new(uri)
    req['User-Agent'] = 'Mozilla/5.0 (compatible; RecipeAtelier/1.0)'
    res = http.request(req)
    res.is_a?(Net::HTTPSuccess) ? res.body : nil
  rescue StandardError
    nil
  end
end
