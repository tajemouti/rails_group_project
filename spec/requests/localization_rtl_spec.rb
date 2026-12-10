require 'rails_helper'

RSpec.describe 'Trilingual & Arabic RTL Localization', type: :request do
  it 'renders Arabic RTL layout and localized developer credit for ?locale=ar' do
    get root_path(locale: 'ar')

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('lang="ar"')
    expect(response.body).to include('dir="rtl"')
    expect(response.body).to include('أجرس التجمعتي')
  end

  it 'renders English LTR layout for ?locale=en' do
    get root_path(locale: 'en')

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('lang="en"')
    expect(response.body).to include('dir="ltr"')
    expect(response.body).to include('Designed &amp; Built by Ajrass Tajemouti')
  end
end
