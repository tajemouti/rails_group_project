require 'rails_helper'

RSpec.describe AiSousChefService do
  let(:user) { User.create!(name: 'Chef Lina', email: 'lina@example.com', password: 'password123') }

  before do
    allow(ENV).to receive(:fetch).and_call_original
    allow(ENV).to receive(:fetch).with('GEMINI_API_KEY', '').and_return('')
    user.foods.create!(food: 'Heirloom Tomatoes', measurement_unit: 'pcs', price: 2, quantity: 4)
    user.foods.create!(food: 'Free-Range Eggs', measurement_unit: 'pcs', price: 1, quantity: 6)
  end

  it 'returns structured English deterministic culinary guidance when GEMINI_API_KEY is absent' do
    result = described_class.new(user: user, locale: :en).call

    expect(result[:source]).to eq('engine')
    expect(result[:suggestedDish][:name]).to eq('Skillet Herb & Garlic Baked Eggs')
    expect(result[:smartSubstitutions].size).to eq(3)
    expect(result[:chefTips].size).to eq(3)
    expect(result[:missingEssentials]).not_to be_empty
  end

  it 'returns structured French deterministic culinary guidance when locale is :fr' do
    result = described_class.new(user: user, locale: :fr).call

    expect(result[:source]).to eq('engine')
    expect(result[:suggestedDish][:name]).to include('Œufs Cocotte')
    expect(result[:smartSubstitutions].first[:original]).to eq('Citrons confits')
    expect(result[:chefTips].size).to eq(3)
  end

  it 'returns structured Arabic deterministic culinary guidance when locale is :ar' do
    result = described_class.new(user: user, locale: :ar).call

    expect(result[:source]).to eq('engine')
    expect(result[:suggestedDish][:name]).to include('شكشوكة')
    expect(result[:smartSubstitutions].first[:original]).to eq('الليمون المرقد')
    expect(result[:chefTips].size).to eq(3)
    expect(result[:missingEssentials]).not_to be_empty
  end
end
