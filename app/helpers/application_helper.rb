module ApplicationHelper
  def format_currency_amount(mad_amount, currency_code = current_currency)
    cfg = ApplicationController::CURRENCIES.fetch(currency_code.to_s.upcase, ApplicationController::CURRENCIES['MAD'])
    converted = (mad_amount.to_f * cfg[:rate]).round(cfg[:code] == 'MAD' ? 0 : 2)
    formatted = number_with_precision(converted, precision: 2, strip_insignificant_zeros: true)
    cfg[:suffix] ? "#{formatted} #{cfg[:symbol]}" : "#{cfg[:symbol]}#{formatted}"
  end
end
