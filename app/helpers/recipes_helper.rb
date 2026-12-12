module RecipesHelper
  DEFAULT_RECIPE_IMAGE = '/images/recipes/default-dish.jpg'.freeze

  RECIPE_IMAGE_FILES = {
    'tagine' => 'tagine.jpg',
    'focaccia' => 'focaccia.jpg',
    'seabass' => 'seabass.jpg',
    'ratatouille' => 'ratatouille.jpg',
    'risotto' => 'risotto.jpg',
    'shakshuka' => 'shakshuka.jpg',
    'aubergine' => 'aubergine.jpg',
    'pesto' => 'pesto.jpg',
    'tart' => 'tart.jpg'
  }.freeze

  def recipe_image_path(recipe)
    return recipe.image_url if recipe.respond_to?(:image_url) && valid_recipe_image_url?(recipe.image_url)

    key = recipe.respond_to?(:image_key) ? recipe.image_key.to_s : recipe.to_s
    filename = RECIPE_IMAGE_FILES[key]
    return DEFAULT_RECIPE_IMAGE if filename.blank?

    full_path = Rails.root.join('public', 'images', 'recipes', filename)
    File.exist?(full_path) ? "/images/recipes/#{filename}" : DEFAULT_RECIPE_IMAGE
  end

  def valid_recipe_image_url?(url)
    return false if url.blank?

    url.start_with?('https://', 'http://', '/images/recipes/', 'data:image/')
  end

  def recipe_gallery_options
    RECIPE_IMAGE_FILES.map do |key, filename|
      {
        key: key,
        label: key.titleize,
        path: "/images/recipes/#{filename}"
      }
    end
  end
end
