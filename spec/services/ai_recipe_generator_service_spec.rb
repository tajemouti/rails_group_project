require 'rails_helper'

RSpec.describe AiRecipeGeneratorService do
  let(:stub_photo_fetcher) do
    Class.new do
      def initialize(_query); end

      def call
        {
          image_url: 'https://example.com/tagine.jpg',
          alternatives: ['https://example.com/tagine.jpg', '/images/recipes/tagine.jpg']
        }
      end
    end
  end

  before do
    allow(ENV).to receive(:fetch).and_call_original
    allow(ENV).to receive(:fetch).with('GEMINI_API_KEY', '').and_return('')
  end

  it 'generates a structured recipe payload with real photo URL and estimated cost in English' do
    result = described_class.new(
      prompt: 'moroccan lamb tagine with prunes',
      locale: :en,
      photo_fetcher: stub_photo_fetcher
    ).call

    expect(result[:source]).to eq('engine')
    expect(result[:name]).to include('Moroccan Lamb Tagine')
    expect(result[:image_url]).to eq('https://example.com/tagine.jpg')
    expect(result[:photo_alternatives].size).to eq(2)
    expect(result[:ingredients]).not_to be_empty
    expect(result[:estimated_cost]).to be > 0
  end

  it 'generates localized French and Arabic drafts' do
    fr = described_class.new(prompt: 'tajine agneau', locale: :fr, photo_fetcher: stub_photo_fetcher).call
    ar = described_class.new(prompt: 'طاجين لحم', locale: :ar, photo_fetcher: stub_photo_fetcher).call

    expect(fr[:name]).to include('Atelier')
    expect(ar[:name]).to include('على طريقة الشيف')
  end
end
