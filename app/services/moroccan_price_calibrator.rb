require 'yaml'

class MoroccanPriceCalibrator
  CONFIG_PATH = Rails.root.join('config/moroccan_market_prices.yml')

  def self.config
    @config ||= YAML.load_file(CONFIG_PATH)
  end

  def self.calibrate(name:, unit:, raw_price: nil)
    normalized_name = name.to_s.downcase.strip
    normalized_unit = normalize_unit(unit)

    category_price = lookup_category_price(normalized_name, normalized_unit)
    return category_price if category_price

    fallback = config['default_by_unit'][normalized_unit] || config['default_by_unit']['default'] || 6
    return fallback if raw_price.nil? || raw_price.to_i <= 0

    raw_price.to_i.clamp(1, fallback * 3)
  end

  def self.lookup_category_price(normalized_name, normalized_unit)
    config['categories'].each_value do |cat|
      next unless cat['keywords'].any? { |kw| normalized_name.include?(kw) }

      prices = cat['prices']
      return (prices[normalized_unit] || prices['default'] || 6).to_i
    end
    nil
  end

  def self.normalize_unit(unit)
    u = unit.to_s.downcase.strip
    return 'cloves' if u.start_with?('clove')
    return 'cups' if u.start_with?('cup')
    return 'pcs' if %w[pc piece pieces unit units slice slices fillet fillets].include?(u)
    return 'bunch' if %w[bunches sprig sprigs handful].include?(u)

    u
  end
end
