# frozen_string_literal: true

require 'rails_helper'

# lalafell.org: 5.0 移行期間のつなぎ。外観の設定で旧 UI を選んだ人には 4.7.7 のウェブ画面を出す
RSpec.describe 'Legacy web UI' do
  let(:user) { Fabricate :user }

  context 'when the user has not chosen the legacy UI' do
    before { sign_in user }

    it 'renders the 5.0 web app' do
      visit root_path

      expect(page)
        .to have_css('script[src*="/packs/application-"]', visible: :all)
        .and have_no_css('script[src*="/packs/legacy/"]', visible: :all)
        .and have_no_css('link[href*="/legacy/styles-"]', visible: :all)
        .and have_no_css('.logo-resources', visible: :all)
    end
  end

  context 'when the user has chosen the legacy UI' do
    before do
      user.settings['web.legacy_ui'] = true
      user.save!
      sign_in user
    end

    it 'renders the 4.7.7 web app with its own stylesheet and logo resources' do
      visit root_path

      expect(page)
        .to have_css('script[src*="/packs/legacy/application-"]', visible: :all)
        .and have_no_css('script[src*="/packs/application-"]', visible: :all)
        .and have_css('link[href*="/legacy/styles-"]', visible: :all)
        .and have_css('.logo-resources svg', visible: :all, count: 2)
      expect(find('.app-holder#mastodon')['data-props'])
        .to eq('{"locale":"en"}')
    end

    it 'keeps the 5.0 look on server-rendered settings pages' do
      visit settings_preferences_appearance_path

      expect(page)
        .to have_no_css('link[href*="/legacy/styles-"]', visible: :all)
        .and have_no_css('.logo-resources', visible: :all)
    end
  end

  context 'when not signed in' do
    it 'renders the 5.0 web app' do
      visit root_path

      expect(page)
        .to have_css('script[src*="/packs/application-"]', visible: :all)
        .and have_no_css('script[src*="/packs/legacy/"]', visible: :all)
    end
  end

  it 'can be switched on from the appearance settings' do
    sign_in user
    visit settings_preferences_appearance_path

    check form_label('defaults.setting_legacy_ui')

    expect { within('form') { click_on submit_button } }
      .to change { user.reload.settings['web.legacy_ui'] }.from(false).to(true)
  end
end
