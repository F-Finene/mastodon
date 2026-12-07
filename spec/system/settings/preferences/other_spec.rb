# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Settings preferences other page' do
  let(:user) { Fabricate :user }

  before { sign_in user }

  it 'Views and updates user prefs' do
    visit settings_preferences_other_path

    expect(page)
      .to have_private_cache_control

    check language_field(:es)
    check language_field(:fr)

    expect { save_changes }
      .to change { user.reload.chosen_languages }.to(%w(es fr))
    expect(page)
      .to have_title(I18n.t('settings.preferences'))
  end

  # lalafell.org: 絵文字リアクションのリアルタイム反映は自分で止められる（管理画面で止めていれば出さない）
  it 'Turns off emoji reaction streaming' do
    visit settings_preferences_other_path

    uncheck I18n.t('simple_form.labels.defaults.setting_emoji_reaction_streaming')

    expect { save_changes }
      .to change { user.reload.settings['emoji_reaction_streaming'] }.from(true).to(false)
  end

  it 'Hides the emoji reaction streaming setting when the admin turned it off' do
    Setting.reaction_streaming = false
    visit settings_preferences_other_path

    expect(page)
      .to have_title(I18n.t('settings.preferences'))
    expect(page)
      .to have_no_field(I18n.t('simple_form.labels.defaults.setting_emoji_reaction_streaming'))
  end

  def save_changes
    within('form') { click_on submit_button }
  end

  def language_field(key)
    LanguagesHelper::SUPPORTED_LOCALES[key].last
  end
end
