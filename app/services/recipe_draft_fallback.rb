module RecipeDraftFallback
  DEFAULT_SUBJECTS = {
    en: 'Mediterranean Herb Roast',
    fr: 'Rôti Méditerranéen aux Herbes',
    ar: 'طبق متوسطي بالأعشاب العطرية'
  }.freeze

  def self.build(prompt:, locale:)
    subject = prompt.presence || DEFAULT_SUBJECTS.fetch(locale, DEFAULT_SUBJECTS[:en])
    case locale
    when :fr then french(subject, prompt)
    when :ar then arabic(subject)
    else english(subject, prompt)
    end
  end

  def self.english(subject, prompt)
    {
      'name' => "Chef's #{subject.split.map(&:capitalize).join(' ')}",
      'cuisine' => 'Mediterranean', 'difficulty' => 'Medium',
      'description' => "A vibrant, kitchen-tested #{subject.downcase} layered with warm olive oil, garlic, and herbs.",
      'preparation_time' => 15, 'cooking_time' => 30, 'servings' => 4,
      'image_search_query' => prompt.presence || 'mediterranean herb roasted dish',
      'steps' => [
        'Prepare and chop all fresh aromatics and vegetables evenly before heating the pan.',
        'Warm extra virgin olive oil over medium heat and gently bloom the crushed garlic.',
        'Sear the main ingredients until lightly golden to build deep caramelized flavor.',
        'Simmer gently with herbs and seasoning for 20 minutes until tender and aromatic.',
        'Finish with fresh herbs and flaky sea salt just before plating.'
      ],
      'ingredients' => [
        { 'name' => 'Extra Virgin Olive Oil', 'measurement_unit' => 'tbsp', 'price' => 2, 'quantity' => 3 },
        { 'name' => 'Garlic Cloves', 'measurement_unit' => 'cloves', 'price' => 1, 'quantity' => 4 },
        { 'name' => 'Heirloom Tomatoes', 'measurement_unit' => 'pcs', 'price' => 2, 'quantity' => 4 },
        { 'name' => 'Fresh Rosemary', 'measurement_unit' => 'bunch', 'price' => 2, 'quantity' => 1 },
        { 'name' => 'Flaky Sea Salt', 'measurement_unit' => 'tsp', 'price' => 1, 'quantity' => 1 }
      ]
    }
  end

  def self.french(subject, prompt)
    {
      'name' => "#{subject.sub(/\A./, &:upcase)} façon Atelier",
      'cuisine' => 'Mediterranean', 'difficulty' => 'Medium',
      'description' => "Une recette savoureuse de #{subject} sublimée par l'huile d'olive vierge, l'ail et les herbes.",
      'preparation_time' => 15, 'cooking_time' => 30, 'servings' => 4,
      'image_search_query' => prompt.presence || 'mediterranean roasted dish',
      'steps' => [
        'Préparez et taillez régulièrement tous les ingrédients et aromates avant de chauffer la poêle.',
        "Faites chauffer l'huile d'olive vierge extra à feu moyen et faites infuser l'ail écrasé.",
        'Saisissez les ingrédients principaux jusqu’à obtenir une belle coloration dorée.',
        'Laissez mijoter doucement 20 minutes avec les herbes fraîches et la fleur de sel.',
        'Servez bien chaud avec un filet d’huile d’olive et quelques feuilles de basilic.'
      ],
      'ingredients' => [
        { 'name' => "Huile d'olive vierge extra", 'measurement_unit' => 'tbsp', 'price' => 2, 'quantity' => 3 },
        { 'name' => "Gousses d'ail", 'measurement_unit' => 'cloves', 'price' => 1, 'quantity' => 4 },
        { 'name' => 'Tomates anciennes', 'measurement_unit' => 'pcs', 'price' => 2, 'quantity' => 4 },
        { 'name' => 'Romarin frais', 'measurement_unit' => 'bunch', 'price' => 2, 'quantity' => 1 },
        { 'name' => 'Fleur de sel', 'measurement_unit' => 'tsp', 'price' => 1, 'quantity' => 1 }
      ]
    }
  end

  def self.arabic(subject)
    {
      'name' => "#{subject} على طريقة الشيف",
      'cuisine' => 'Mediterranean', 'difficulty' => 'Medium',
      'description' => "وصفة غنية ومنزلية لتحضير #{subject} بزيت الزيتون البكر الممتاز والثوم والأعشاب العطرية.",
      'preparation_time' => 15, 'cooking_time' => 30, 'servings' => 4,
      'image_search_query' => 'mediterranean dish herbs olive oil',
      'steps' => [
        'جهّز وقطّع جميع المكونات والخضار والأعشاب الطازجة بشكل متساوٍ قبل التسخين.',
        'سخّن زيت الزيتون البكر الممتاز على نار متوسطة وأضف الثوم المهروس حتى تفوح رائحته.',
        'شوّح المكونات الأساسية حتى تكتسب لوناً ذهبياً شهياً ونكهة غنية.',
        'اترك الطبق ينضج على نار هادئة لمدة 20 دقيقة مع الأعشاب وملح البحر.',
        'قدّمه ساخناً مع لمسة من الأعشاب الطازجة ورشة زيت زيتون.'
      ],
      'ingredients' => [
        { 'name' => 'زيت زيتون بكر ممتاز', 'measurement_unit' => 'tbsp', 'price' => 2, 'quantity' => 3 },
        { 'name' => 'فصوص ثوم', 'measurement_unit' => 'cloves', 'price' => 1, 'quantity' => 4 },
        { 'name' => 'طماطم بلدية ناضجة', 'measurement_unit' => 'pcs', 'price' => 2, 'quantity' => 4 },
        { 'name' => 'إكليل الجبل الطازج', 'measurement_unit' => 'bunch', 'price' => 2, 'quantity' => 1 },
        { 'name' => 'رقائق ملح بحري', 'measurement_unit' => 'tsp', 'price' => 1, 'quantity' => 1 }
      ]
    }
  end
end
