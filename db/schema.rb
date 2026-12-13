# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[7.2].define(version: 2026_12_13_201000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "plpgsql"

  create_table "chef_follows", force: :cascade do |t|
    t.bigint "follower_id", null: false
    t.bigint "followed_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["followed_id"], name: "index_chef_follows_on_followed_id"
    t.index ["follower_id", "followed_id"], name: "index_chef_follows_on_follower_id_and_followed_id", unique: true
    t.index ["follower_id"], name: "index_chef_follows_on_follower_id"
  end

  create_table "foods", force: :cascade do |t|
    t.string "food"
    t.string "measurement_unit"
    t.integer "price"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id"
    t.integer "quantity", default: 1, null: false
    t.jsonb "translations", default: {}, null: false
    t.index ["user_id", "food"], name: "index_foods_on_user_id_and_food"
    t.index ["user_id"], name: "index_foods_on_user_id"
  end

  create_table "inventories", force: :cascade do |t|
    t.string "name"
    t.text "description"
    t.bigint "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_inventories_on_user_id"
  end

  create_table "inventory_foods", force: :cascade do |t|
    t.bigint "quantity"
    t.bigint "inventory_id", null: false
    t.bigint "food_id", null: false
    t.integer "user"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["food_id"], name: "index_inventory_foods_on_food_id"
    t.index ["inventory_id"], name: "index_inventory_foods_on_inventory_id"
  end

  create_table "meal_plan_entries", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "recipe_id", null: false
    t.integer "day_of_week", null: false
    t.string "meal_slot", default: "dinner", null: false
    t.decimal "servings_multiplier", precision: 4, scale: 2, default: "1.0", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["recipe_id"], name: "index_meal_plan_entries_on_recipe_id"
    t.index ["user_id", "day_of_week", "meal_slot"], name: "idx_on_user_id_day_of_week_meal_slot_d165372845"
    t.index ["user_id"], name: "index_meal_plan_entries_on_user_id"
  end

  create_table "recipe_bookmarks", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "recipe_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["recipe_id"], name: "index_recipe_bookmarks_on_recipe_id"
    t.index ["user_id", "recipe_id"], name: "index_recipe_bookmarks_on_user_id_and_recipe_id", unique: true
    t.index ["user_id"], name: "index_recipe_bookmarks_on_user_id"
  end

  create_table "recipe_comments", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "recipe_id", null: false
    t.text "body", null: false
    t.boolean "made_it", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["recipe_id", "created_at"], name: "index_recipe_comments_on_recipe_id_and_created_at"
    t.index ["recipe_id"], name: "index_recipe_comments_on_recipe_id"
    t.index ["user_id"], name: "index_recipe_comments_on_user_id"
  end

  create_table "recipe_foods", force: :cascade do |t|
    t.integer "quantity"
    t.bigint "recipe_id", null: false
    t.bigint "food_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "ingredient_name"
    t.string "measurement_unit", default: "pcs", null: false
    t.decimal "unit_price", precision: 10, scale: 2, default: "0.0", null: false
    t.jsonb "translations", default: {}, null: false
    t.index ["food_id"], name: "index_recipe_foods_on_food_id"
    t.index ["recipe_id", "food_id"], name: "index_recipe_foods_on_recipe_id_and_food_id", unique: true
    t.index ["recipe_id"], name: "index_recipe_foods_on_recipe_id"
  end

  create_table "recipe_likes", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "recipe_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["recipe_id"], name: "index_recipe_likes_on_recipe_id"
    t.index ["user_id", "recipe_id"], name: "index_recipe_likes_on_user_id_and_recipe_id", unique: true
    t.index ["user_id"], name: "index_recipe_likes_on_user_id"
  end

  create_table "recipes", force: :cascade do |t|
    t.string "name"
    t.integer "preparation_time"
    t.integer "cooking_time"
    t.text "description"
    t.boolean "public", default: true
    t.bigint "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "cuisine", default: "Mediterranean", null: false
    t.string "difficulty", default: "Medium", null: false
    t.integer "servings", default: 4, null: false
    t.string "image_key"
    t.text "steps"
    t.jsonb "translations", default: {}, null: false
    t.text "image_url"
    t.string "external_source"
    t.string "external_id"
    t.integer "likes_count", default: 0, null: false
    t.integer "comments_count", default: 0, null: false
    t.index ["cuisine"], name: "index_recipes_on_cuisine"
    t.index ["difficulty"], name: "index_recipes_on_difficulty"
    t.index ["external_source", "external_id"], name: "index_recipes_on_external_source_and_external_id", unique: true, where: "((external_source IS NOT NULL) AND (external_id IS NOT NULL))"
    t.index ["external_source"], name: "index_recipes_on_external_source"
    t.index ["public", "updated_at"], name: "index_recipes_on_public_and_updated_at"
    t.index ["user_id", "updated_at"], name: "index_recipes_on_user_id_and_updated_at"
    t.index ["user_id"], name: "index_recipes_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "name"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.boolean "demo_sandbox", default: false, null: false
    t.datetime "demo_expires_at"
    t.string "role", default: "user", null: false
    t.text "bio"
    t.text "avatar_url"
    t.string "culinary_specialty"
    t.string "location"
    t.index ["demo_expires_at"], name: "index_users_on_demo_expires_at"
    t.index ["demo_sandbox"], name: "index_users_on_demo_sandbox"
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
    t.index ["role"], name: "index_users_on_role"
  end

  add_foreign_key "chef_follows", "users", column: "followed_id", on_delete: :cascade
  add_foreign_key "chef_follows", "users", column: "follower_id", on_delete: :cascade
  add_foreign_key "foods", "users"
  add_foreign_key "inventories", "users"
  add_foreign_key "inventory_foods", "foods"
  add_foreign_key "inventory_foods", "inventories"
  add_foreign_key "meal_plan_entries", "recipes"
  add_foreign_key "meal_plan_entries", "users"
  add_foreign_key "recipe_bookmarks", "recipes", on_delete: :cascade
  add_foreign_key "recipe_bookmarks", "users", on_delete: :cascade
  add_foreign_key "recipe_comments", "recipes", on_delete: :cascade
  add_foreign_key "recipe_comments", "users", on_delete: :cascade
  add_foreign_key "recipe_foods", "foods", on_delete: :nullify
  add_foreign_key "recipe_foods", "recipes"
  add_foreign_key "recipe_likes", "recipes", on_delete: :cascade
  add_foreign_key "recipe_likes", "users", on_delete: :cascade
  add_foreign_key "recipes", "users"
end
