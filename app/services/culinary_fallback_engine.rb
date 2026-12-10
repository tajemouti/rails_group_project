class CulinaryFallbackEngine
  def initialize(user: nil, recipe: nil, locale: :en)
    @user = user
    @recipe = recipe
    @locale = locale == :fr ? :fr : :en
  end

  def call
    @locale == :fr ? french_payload : english_payload
  end

  private

  def pantry_names
    @pantry_names ||= begin
      names = []
      names.concat(@recipe.recipe_foods.includes(:food).map { |rf| rf.food.food }) if @recipe.present?
      names.concat(@user.foods.where('quantity > 0').pluck(:food)) if @user.present?
      names.uniq
    end
  end

  def english_payload
    {
      source: 'engine',
      suggestedDish: english_suggested_dish,
      smartSubstitutions: english_substitutions,
      chefTips: english_tips,
      missingEssentials: ['Smoked Paprika', 'Sherry Vinegar', 'Toasted Pine Nuts', 'Vegetable Stock']
    }
  end

  def french_payload
    {
      source: 'engine',
      suggestedDish: french_suggested_dish,
      smartSubstitutions: french_substitutions,
      chefTips: french_tips,
      missingEssentials: ['Paprika fumé', 'Vinaigre de Xérès', 'Pignons de pin grillés', 'Bouillon de légumes']
    }
  end

  def english_suggested_dish
    if @recipe.present?
      return {
        name: "Bistro Pairing for #{@recipe.name}",
        prepTime: '15 min',
        description: "Serve with shaved fennel and citrus salad in olive oil to balance #{@recipe.cuisine} aromatics."
      }
    end

    joined = pantry_names.join(' ').downcase
    if joined.include?('tomato') && joined.include?('egg')
      {
        name: 'Skillet Herb & Garlic Baked Eggs',
        prepTime: '20 min',
        description: 'Simmer ripe tomatoes with crushed garlic and olive oil, then poach eggs in the bubbling sauce.'
      }
    elsif joined.include?('rice') || joined.include?('mushroom')
      {
        name: 'Warm Herb & Roasted Garlic Pilaf',
        prepTime: '25 min',
        description: 'Toast grains in olive oil with rosemary and garlic, finishing with a bright squeeze of citrus.'
      }
    else
      {
        name: 'Mediterranean Pantry Warm Skillet Bowl',
        prepTime: '20 min',
        description: 'Pan-roast stocked vegetables with garlic, olive oil, and sea salt for a fast weeknight plate.'
      }
    end
  end

  def french_suggested_dish
    if @recipe.present?
      return {
        name: "Accord Bistrot pour #{@recipe.name}",
        prepTime: '15 min',
        description: "Servez avec une salade de fenouil croquant aux agrumes et huile d'olive vierge."
      }
    end

    joined = pantry_names.join(' ').downcase
    if joined.include?('tomato') && joined.include?('egg')
      {
        name: 'Œufs Cocotte aux Tomates & Herbes',
        prepTime: '20 min',
        description: "Faites compoter les tomates à l'ail et à l'huile d'olive avant d'y pocher les œufs."
      }
    elsif joined.include?('rice') || joined.include?('mushroom')
      {
        name: 'Pilaf Parfumé au Romarin & Ail Rôti',
        prepTime: '25 min',
        description: "Nacrez les grains dans l'huile d'olive avec du romarin frais, de l'ail et du citron."
      }
    else
      {
        name: 'Poêlée Méditerranéenne du Garde-Manger',
        prepTime: '20 min',
        description: "Faites rôtir vos ingrédients à l'huile d'olive, ail et fleur de sel pour un dîner rapide."
      }
    end
  end

  def english_substitutions
    [
      {
        original: 'Preserved Lemons',
        substitute: 'Fresh lemon zest + 1/2 tsp flaky sea salt',
        note: 'Bright citrus punch without waiting weeks to cure.'
      },
      {
        original: 'Saffron Threads',
        substitute: 'Pinch of turmeric + smoked paprika',
        note: 'Delivers warm golden color and gentle earthy depth.'
      },
      {
        original: 'Greek Feta Cheese',
        substitute: 'Crumbled goat cheese or ricotta salata',
        note: 'Keeps the salty, creamy contrast over warm dishes.'
      }
    ]
  end

  def french_substitutions
    [
      {
        original: 'Citrons confits',
        substitute: 'Zeste de citron frais + 1/2 c. à café de fleur de sel',
        note: 'Apporte une fraîcheur citronnée immédiate.'
      },
      {
        original: 'Pistils de safran',
        substitute: 'Pincée de curcuma + paprika fumé',
        note: 'Offre une belle teinte dorée et une chaleur douce.'
      },
      {
        original: 'Feta grecque',
        substitute: 'Fromage de chèvre frais ou ricotta salée',
        note: 'Préserve le contraste salé et crémeux sur les plats chauds.'
      }
    ]
  end

  def english_tips
    [
      'Salt aromatics lightly as soon as they hit warm olive oil to draw out moisture and prevent scorching.',
      'Reserve half a cup of starchy cooking liquid or broth to emulsify sauces off the heat for a glossy finish.',
      'Add delicate fresh herbs like basil only in the final 30 seconds so their essential oils stay vibrant.'
    ]
  end

  def french_tips
    [
      "Salez légèrement les aromates dès leur entrée dans l'huile tiède pour libérer leurs sucs sans les brûler.",
      "Réservez une demi-tasse de bouillon ou d'eau de cuisson pour émulsionner la sauce hors du feu.",
      'Ajoutez les herbes délicates comme le basilic au tout dernier moment pour préserver tout leur parfum.'
    ]
  end
end
