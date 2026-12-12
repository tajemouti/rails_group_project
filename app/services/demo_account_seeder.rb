class DemoAccountSeeder
  DEMO_EMAIL = 'chef@recipeatelier.app'.freeze
  DEMO_PASSWORD = 'ChefAtelier2026!'.freeze

  def self.seed_all!
    demo_user = ensure_demo_chef!
    seed_community_chefs!
    seed_extended_catalog!
    demo_user
  end

  def self.ensure_demo_chef!
    user = find_or_create_user!(email: DEMO_EMAIL, name: 'Chef Ajrass')
    foods_by_name = seed_demo_foods!(user)
    seed_demo_recipes!(user, foods_by_name)
    user
  end

  def self.create_ephemeral_sandbox!
    DemoSandboxCleaner.purge_expired!
    token = SecureRandom.hex(6)
    password = SecureRandom.hex(16)
    user = User.create!(
      email: "demo_#{token}@sandbox.recipe-atelier.local",
      name: 'Chef Demo',
      password: password,
      password_confirmation: password,
      demo_sandbox: true,
      demo_expires_at: 2.hours.from_now
    )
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

  def self.seed_extended_catalog!
    chefs = [
      find_or_create_user!(email: 'nadia@recipeatelier.app', name: 'Chef Nadia El-Mansouri'),
      find_or_create_user!(email: 'elena@recipeatelier.app', name: 'Chef Elena Moretti'),
      find_or_create_user!(email: 'karim@recipeatelier.app', name: 'Chef Karim Benali')
    ]

    DemoSeedCatalog.extended_recipes.each_with_index do |entry, idx|
      chef = chefs[idx % chefs.length]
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
    calibrated_price = MoroccanPriceCalibrator.calibrate(
      name: attrs[:food],
      unit: attrs[:measurement_unit],
      raw_price: attrs[:price]
    )
    if food.new_record?
      food.measurement_unit = attrs[:measurement_unit]
      food.quantity = attrs[:quantity]
    end
    food.price = calibrated_price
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
      image_url: attrs[:image_url],
      description: attrs[:description],
      steps: attrs[:steps],
      translations: normalize_translations(attrs[:translations])
    )
    recipe.save!
    recipe
  end

  def self.attach_community_foods!(chef, recipe, foods)
    Array(foods).each do |food_attrs|
      food = upsert_food!(chef, food_attrs)
      rf = recipe.recipe_foods.find_or_initialize_by(food: food)
      rf.quantity = food_attrs[:recipe_qty] || food_attrs[:quantity] || 1
      rf.save!
    end
  end

  def self.normalize_translations(raw)
    return {} if raw.blank?

    raw.deep_stringify_keys
  end
end
