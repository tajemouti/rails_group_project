require 'rails_helper'

RSpec.describe RecipesHelper, type: :helper do
  let(:user) { User.create!(name: 'Chef Photo', email: 'photo@example.com', password: 'password123') }

  it 'maps valid image_key to local public JPEG path' do
    recipe = user.recipes.build(image_key: 'tagine')
    expect(helper.recipe_image_path(recipe)).to eq('/images/recipes/tagine.jpg')
  end

  it 'falls back to default-dish.jpg when image_key is blank or unknown' do
    blank_recipe = user.recipes.build(image_key: nil)
    unknown_recipe = user.recipes.build(image_key: 'nonexistent')
    expect(helper.recipe_image_path(blank_recipe)).to eq('/images/recipes/default-dish.jpg')
    expect(helper.recipe_image_path(unknown_recipe)).to eq('/images/recipes/default-dish.jpg')
  end

  it 'ensures every seeded catalog image_key and default photo exists and is non-empty' do
    all_keys = (DemoSeedCatalog.demo_recipes + DemoSeedCatalog.community_recipes).map { |r| r[:image_key] }.uniq
    expect(all_keys).not_to be_empty

    all_keys.each do |key|
      path = helper.recipe_image_path(key)
      expect(path).to eq("/images/recipes/#{key}.jpg")
      disk_path = Rails.root.join('public', path.delete_prefix('/'))
      expect(File.exist?(disk_path)).to be(true), "Missing file: #{disk_path}"
      expect(File.size(disk_path)).to be > 15_000
    end

    default_file = Rails.root.join('public/images/recipes/default-dish.jpg')
    expect(File.exist?(default_file)).to be(true)
    expect(File.size(default_file)).to be > 15_000
  end
end
