class Food < ApplicationRecord
  MEASUREMENT_UNITS = %w[g kg ml l pcs tbsp tsp cups cloves bunch pinch slice can].freeze
  UNIT_TRANSLATIONS = {
    'g' => { 'en' => 'g', 'fr' => 'g', 'ar' => 'غ' },
    'kg' => { 'en' => 'kg', 'fr' => 'kg', 'ar' => 'كغ' },
    'ml' => { 'en' => 'ml', 'fr' => 'ml', 'ar' => 'مل' },
    'l' => { 'en' => 'L', 'fr' => 'L', 'ar' => 'لتر' },
    'pcs' => { 'en' => 'pcs', 'fr' => 'pièces', 'ar' => 'حبة' },
    'pc' => { 'en' => 'pc', 'fr' => 'pièce', 'ar' => 'حبة' },
    'piece' => { 'en' => 'piece', 'fr' => 'pièce', 'ar' => 'حبة' },
    'pieces' => { 'en' => 'pieces', 'fr' => 'pièces', 'ar' => 'حبة' },
    'tbsp' => { 'en' => 'tbsp', 'fr' => 'c. à soupe', 'ar' => 'ملعقة كبيرة' },
    'tsp' => { 'en' => 'tsp', 'fr' => 'c. à café', 'ar' => 'ملعقة صغيرة' },
    'cup' => { 'en' => 'cup', 'fr' => 'tasse', 'ar' => 'كوب' },
    'cups' => { 'en' => 'cups', 'fr' => 'tasses', 'ar' => 'كوب' },
    'clove' => { 'en' => 'clove', 'fr' => 'gousse', 'ar' => 'فص' },
    'cloves' => { 'en' => 'cloves', 'fr' => 'gousses', 'ar' => 'فص' },
    'bunch' => { 'en' => 'bunch', 'fr' => 'botte', 'ar' => 'حزمة' },
    'pinch' => { 'en' => 'pinch', 'fr' => 'pincée', 'ar' => 'رشة' },
    'slice' => { 'en' => 'slice', 'fr' => 'tranche', 'ar' => 'شريحة' },
    'slices' => { 'en' => 'slices', 'fr' => 'tranches', 'ar' => 'شرائح' },
    'can' => { 'en' => 'can', 'fr' => 'boîte', 'ar' => 'علبة' },
    'oz' => { 'en' => 'oz', 'fr' => 'oz', 'ar' => 'أونصة' },
    'lb' => { 'en' => 'lb', 'fr' => 'lb', 'ar' => 'رطل' },
    'pack' => { 'en' => 'pack', 'fr' => 'paquet', 'ar' => 'عبوة' }
  }.freeze

  belongs_to :user
  has_many :inventory_foods, foreign_key: :food_id, dependent: :destroy
  has_many :recipe_foods, foreign_key: :food_id, dependent: :nullify

  validates :food, :measurement_unit, :price, :quantity, presence: true
  validates :price, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :quantity, numericality: { only_integer: true, greater_than_or_equal_to: 0 }

  scope :alphabetical, -> { order(Arel.sql('LOWER(food) ASC')) }
  scope :in_stock_only, -> { where('quantity > 0') }
  scope :out_of_stock_only, -> { where('quantity <= 0') }
  scope :search_by_name, lambda { |query|
    return all if query.blank?

    pattern = "%#{sanitize_sql_like(query.strip)}%"
    where('foods.food ILIKE :q OR CAST(foods.translations AS TEXT) ILIKE :q', q: pattern)
  }

  def self.translate_unit(unit, locale = I18n.locale)
    raw = unit.to_s.strip
    return raw if raw.blank?

    UNIT_TRANSLATIONS.dig(raw.downcase, locale.to_s) || raw
  end

  def name
    food
  end

  def localized_name(locale = I18n.locale)
    translated_field('name', locale).presence || food
  end

  def localized_measurement_unit(locale = I18n.locale)
    translated = translated_field('measurement_unit', locale)
    return translated if translated.present? && !untranslated_english_unit?(translated, locale)

    Food.translate_unit(measurement_unit, locale)
  end

  def in_stock?
    quantity.to_i.positive?
  end

  private

  def untranslated_english_unit?(val, locale)
    locale.to_s != 'en' && UNIT_TRANSLATIONS.key?(val.to_s.strip.downcase)
  end

  def translated_field(field, locale)
    return nil if translations.blank?

    translations.dig(locale.to_s, field)
  end
end
