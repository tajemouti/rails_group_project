require 'rails_helper'

RSpec.describe 'Devise Views, Trilingual /users/edit & Resilient Password Recovery', type: :request do
  let!(:chef) { User.create!(name: 'Chef Salma', email: 'salma_devise@example.com', password: 'password123') }
  let!(:super_admin) { User.create!(name: 'Ajrass Admin', email: 'tajemouti@gmail.com', password: 'password123') }

  describe 'GET /users/password/new & /users/password/edit across EN / FR / AR' do
    {
      en: 'Reset Your Password',
      fr: 'Réinitialiser le Mot de Passe',
      ar: 'استعادة كلمة المرور'
    }.each do |loc, expected_heading|
      it "renders password recovery pages cleanly in #{loc.upcase} with 200 OK" do
        get new_user_password_path(locale: loc)
        expect(response).to have_http_status(:ok)
        expect(response.body).to include(expected_heading)

        get edit_user_password_path(reset_password_token: 'sample-token', locale: loc)
        expect(response).to have_http_status(:ok)
      end
    end
  end

  describe 'POST /users/password resilient error handling' do
    it 'rescues SMTP/network delivery errors gracefully without raising 500' do
      allow(User).to receive(:send_reset_password_instructions).and_raise(Net::OpenTimeout, 'SMTP port 587 blocked')

      post user_password_path(locale: :en), params: { user: { email: chef.email } }
      expect(response).to redirect_to(new_user_password_path)
      follow_redirect!
      expect(response).to have_http_status(:ok)
      expect(response.body).to include('We could not send the password reset email right now.')
    end
  end

  describe 'GET /users/edit redesigned & localized across EN / FR / AR' do
    {
      en: 'Account Security &amp; Credentials',
      fr: 'Sécurité du Compte &amp; Identifiants',
      ar: 'أمان الحساب وكلمة المرور'
    }.each do |loc, expected_title|
      it "renders styled editorial /users/edit in #{loc.upcase} without raw Devise copy" do
        sign_in chef
        get edit_user_registration_path(locale: loc)

        expect(response).to have_http_status(:ok)
        expect(response.body).to include(expected_title)
        expect(response.body).not_to include('Unhappy?')
        expect(response.body).to include('data-turbo-confirm')
      end
    end

    it 'protects super_admin accounts from accidental deletion on /users/edit' do
      sign_in super_admin
      get edit_user_registration_path(locale: :en)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('Account deletion is disabled here')
      expect(response.body).not_to include('Delete My Account')
    end
  end
end
