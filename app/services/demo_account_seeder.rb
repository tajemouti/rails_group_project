class DemoAccountSeeder
  DEMO_EMAIL = 'chef@recipeatelier.app'.freeze
  DEMO_PASSWORD = 'ChefAtelier2026!'.freeze
  SEED_CHEF_EMAILS = [
    DEMO_EMAIL,
    'nadia@recipeatelier.app',
    'elena@recipeatelier.app',
    'karim@recipeatelier.app',
    'marco@recipeatelier.app',
    'youssef@recipeatelier.app'
  ].freeze

  def self.seed_all!
    User.where('LOWER(email) = ?', User::SUPER_ADMIN_EMAIL).update_all(role: 'super_admin')
    demo_user = ensure_catalog_chef!
    purge_legacy_seeded_recipes!
    seed_themealdb_catalog!(demo_user)
    demo_user
  end

  def self.ensure_catalog_chef!
    user = find_or_create_user!(email: DEMO_EMAIL, name: 'Chef Ajrass')
    seed_demo_foods!(user)
    user
  end

  def self.ensure_demo_chef!
    ensure_catalog_chef!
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
    seed_demo_foods!(user)
    seed_sandbox_starter_recipes!(user)
    user
  end

  def self.purge_legacy_seeded_recipes!
    seed_user_ids = User.where(email: SEED_CHEF_EMAILS).pluck(:id)
    return if seed_user_ids.empty?

    Recipe.where(user_id: seed_user_ids)
      .where("external_source IS NULL OR external_source != 'themealdb'")
      .destroy_all
  end

  def self.seed_themealdb_catalog!(demo_user)
    chefs = [
      demo_user,
      find_or_create_user!(email: 'nadia@recipeatelier.app', name: 'Chef Nadia El-Mansouri'),
      find_or_create_user!(email: 'elena@recipeatelier.app', name: 'Chef Elena Moretti'),
      find_or_create_user!(email: 'karim@recipeatelier.app', name: 'Chef Karim Benali')
    ]

    DemoSeedCatalog.themealdb_recipes.each_with_index do |entry, idx|
      chef = chefs[idx % chefs.length]
      recipe = upsert_themealdb_recipe!(chef, entry)
      attach_foods!(chef, recipe, entry[:foods])
    end
  end

  def self.seed_sandbox_starter_recipes!(user)
    DemoSeedCatalog.themealdb_recipes.first(4).each do |entry|
      sandbox_entry = entry.merge(external_id: "sandbox_#{user.id}_#{entry[:external_id]}")
      recipe = upsert_themealdb_recipe!(user, sandbox_entry)
      attach_foods!(user, recipe, entry[:foods])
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

  def self.upsert_food!(user, attrs)
    food = user.foods.find_or_initialize_by(food: attrs[:food])
    calibrated_price = MoroccanPriceCalibrator.calibrate(
      name: attrs[:food],
      unit: attrs[:measurement_unit],
      raw_price: attrs[:price]
    )
    if food.new_record?
      food.measurement_unit = attrs[:measurement_unit]
      food.quantity = attrs[:quantity] || 0
    end
    food.price = calibrated_price
    food.translations = normalize_translations(attrs[:translations])
    food.save!
    food
  end

  def self.upsert_themealdb_recipe!(user, attrs)
    recipe = Recipe.find_or_initialize_by(external_source: 'themealdb', external_id: attrs[:external_id].to_s)
    recipe.assign_attributes(
      user: user,
      name: attrs[:name],
      cuisine: attrs[:cuisine],
      difficulty: attrs[:difficulty],
      servings: attrs[:servings] || 4,
      preparation_time: attrs[:preparation_time],
      cooking_time: attrs[:cooking_time],
      public: true,
      image_key: nil,
      image_url: attrs[:image_url],
      description: attrs[:description],
      steps: attrs[:steps],
      translations: normalize_translations(attrs[:translations])
    )
    recipe.save!
    recipe
  end

  def self.attach_foods!(chef, recipe, foods)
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
