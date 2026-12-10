class DemoAccountSeeder
  DEMO_EMAIL = 'chef@recipeatelier.app'.freeze
  DEMO_PASSWORD = 'ChefAtelier2026!'.freeze

  def self.seed_all!
    demo_user = ensure_demo_chef!
    seed_community_chefs!
    demo_user
  end

  def self.ensure_demo_chef!
    user = find_or_create_user!(email: DEMO_EMAIL, name: 'Chef Ajrass')
    foods_by_name = seed_demo_foods!(user)
    seed_demo_recipes!(user, foods_by_name)
    user
  end

  def self.seed_community_chefs!
    DemoSeedCatalog.community_recipes.each do |entry|
      chef = find_or_create_user!(email: entry[:chef_email], name: entry[:chef_name])
      recipe = upsert_recipe!(chef, entry.merge(public: true))
      attach_community_foods!(chef, recipe, entry[:foods])
    end
  end

  def self.find_or_create_user!(email:, name:)
    User.find_or_create_by!(email: email) do |u|
      u.name = name
      u.password = DEMO_PASSWORD
      u.password_confirmation = DEMO_PASSWORD
    end
  end

  def self.seed_demo_foods!(user)
    DemoSeedCatalog.demo_foods.each_with_object({}) do |attrs, map|
      food = upsert_food!(user, attrs)
      map[food.food] = food
    end
  end

  def self.seed_demo_recipes!(user, foods_by_name)
    DemoSeedCatalog.demo_recipes.each do |attrs|
      recipe = upsert_recipe!(user, attrs)
      attrs[:ingredients].each do |food_name, qty|
        food = foods_by_name[food_name.to_s]
        next unless food

        rf = recipe.recipe_foods.find_or_initialize_by(food: food)
        rf.quantity = qty
        rf.save!
      end
    end
  end

  def self.upsert_food!(user, attrs)
    food = user.foods.find_or_initialize_by(food: attrs[:food])
    if food.new_record?
      food.measurement_unit = attrs[:measurement_unit]
      food.price = attrs[:price]
      food.quantity = attrs[:quantity]
    end
    food.translations = normalize_translations(attrs[:translations])
    food.save!
    food
  end

  def self.upsert_recipe!(user, attrs)
    recipe = user.recipes.find_or_initialize_by(name: attrs[:name])
    recipe.assign_attributes(
      cuisine: attrs[:cuisine],
      difficulty: attrs[:difficulty],
      servings: attrs[:servings],
      preparation_time: attrs[:preparation_time],
      cooking_time: attrs[:cooking_time],
      public: attrs[:public],
      image_key: attrs[:image_key],
      description: attrs[:description],
      steps: attrs[:steps],
      translations: normalize_translations(attrs[:translations])
    )
    recipe.save!
    recipe
  end

  def self.attach_community_foods!(chef, recipe, foods)
    foods.each do |food_attrs|
      food = upsert_food!(chef, food_attrs)
      rf = recipe.recipe_foods.find_or_initialize_by(food: food)
      rf.quantity = food_attrs[:recipe_qty]
      rf.save!
    end
  end

  def self.normalize_translations(raw)
    return {} if raw.blank?

    raw.deep_stringify_keys
  end
end
