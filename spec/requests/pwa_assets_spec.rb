require 'rails_helper'

RSpec.describe 'PWA Manifest & Offline Assets', type: :request do
  it 'provides valid manifest.webmanifest, service-worker.js, offline.html, and PNG icons' do
    manifest_path = Rails.root.join('public/manifest.webmanifest')
    sw_path = Rails.root.join('public/service-worker.js')
    offline_path = Rails.root.join('public/offline.html')

    expect(File.exist?(manifest_path)).to be(true)
    manifest = JSON.parse(File.read(manifest_path))
    expect(manifest['name']).to eq('Recipe Atelier')
    expect(manifest['display']).to eq('standalone')
    expect(manifest['icons'].size).to be >= 2

    expect(File.exist?(sw_path)).to be(true)
    sw_body = File.read(sw_path)
    expect(sw_body).to include('recipe-atelier-offline-v3')
    expect(sw_body).to include('COLD_START_TIMEOUT_MS')
    expect(sw_body).to include('SW_RENDER_WAKING')
    expect(File.exist?(offline_path)).to be(true)
    expect(File.size(Rails.root.join('public/icons/icon-192.png'))).to be > 100
    expect(File.size(Rails.root.join('public/icons/icon-512.png'))).to be > 100
  end
end
