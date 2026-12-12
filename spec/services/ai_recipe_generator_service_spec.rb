require 'rails_helper'

RSpec.describe AiRecipeGeneratorService do
  let(:stub_photo_fetcher) do
    Class.new do
      def initialize(_query, exclude_urls: []); end

      def call
        {
          image_url: 'https://example.com/tagine.jpg',
          alternatives: ['https://example.com/tagine.jpg', 'https://example.com/tagine-2.jpg']
        }
      end
    end
  end

  before do
    allow(ENV).to receive(:fetch).and_call_original
    allow(ENV).to receive(:fetch).with('GEMINI_API_KEY', '').and_return('')
  end

  it 'generates a trilingual (en/fr/ar) recipe draft with real photo URL and estimated cost' do
    result = described_class.new(
      prompt: 'lamb tagine',
      locale: :en,
      photo_fetcher: stub_photo_fetcher
    ).call

    expect(result[:source]).to eq('engine')
    expect(result[:translations].keys).to match_array(%w[en fr ar])
    expect(result[:translations]['en']['name']).to include('lamb tagine')
    expect(result[:translations]['fr']['name']).to include('lamb tagine')
    expect(result[:translations]['ar']['name']).to include('lamb tagine')
    expect(result[:image_url]).to eq('https://example.com/tagine.jpg')
    expect(result[:ingredients].first[:translations].keys).to match_array(%w[en fr ar])
    expect(result[:estimated_cost]).to be > 0
  end

  it 'generates a distinct recipe when Regenerate passes avoid_title and variation' do
    first_draft = described_class.new(
      prompt: 'lamb tagine', locale: :en, variation: 0, photo_fetcher: stub_photo_fetcher
    ).call
    second_draft = described_class.new(
      prompt: 'lamb tagine', locale: :en, variation: 1, avoid_title: first_draft[:name],
      photo_fetcher: stub_photo_fetcher
    ).call

    expect(second_draft[:name]).not_to eq(first_draft[:name])
  end
end
