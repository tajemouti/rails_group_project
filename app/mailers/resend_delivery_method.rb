require 'net/http'
require 'json'

class ResendDeliveryMethod
  ENDPOINT = URI('https://api.resend.com/emails')

  def initialize(settings = {})
    @api_key = settings[:api_key] || ENV.fetch('RESEND_API_KEY', nil)
  end

  def deliver!(mail)
    raise 'RESEND_API_KEY is not configured' if @api_key.blank?

    http = Net::HTTP.new(ENDPOINT.host, ENDPOINT.port)
    http.use_ssl = true
    http.open_timeout = 8
    http.read_timeout = 8

    request = Net::HTTP::Post.new(ENDPOINT.request_uri)
    request['Authorization'] = "Bearer #{@api_key}"
    request['Content-Type'] = 'application/json'
    request.body = build_payload(mail).to_json

    response = http.request(request)
    return response if response.is_a?(Net::HTTPSuccess)

    raise "Resend API error (#{response.code}): #{response.body.to_s.truncate(300)}"
  end

  private

  def build_payload(mail)
    payload = {
      from: Array(mail.from).first || ENV.fetch('MAILER_FROM', 'Recipe Atelier <onboarding@resend.dev>'),
      to: Array(mail.to),
      subject: mail.subject.to_s
    }
    html_part = extract_html_part(mail)
    text_part = extract_text_part(mail, html_part)
    payload[:html] = html_part if html_part.present?
    payload[:text] = text_part if text_part.present?
    payload
  end

  def extract_html_part(mail)
    return mail.html_part.decoded if mail.html_part

    mail.body.decoded if mail.content_type.to_s.include?('html')
  end

  def extract_text_part(mail, html_part)
    return mail.text_part.decoded if mail.text_part

    mail.body.decoded if html_part.nil?
  end
end
