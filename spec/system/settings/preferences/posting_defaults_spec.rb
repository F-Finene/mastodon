# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Settings preferences posting defaults page' do
  let(:user) { Fabricate :user }

  before { sign_in user }

  it 'Views and updates user prefs' do
    visit settings_preferences_posting_defaults_path

    expect(page)
      .to have_private_cache_control

    check mark_sensitive_field

    expect { save_changes }
      .to change { user.reload.settings.default_sensitive }.to(true)
    expect(page)
      .to have_title(I18n.t('preferences.posting_defaults'))
  end

  # lalafell.org: 既定の公開範囲は 4.7.7 と同じ 1 つの選択で、ひかえめな公開も選べる
  it 'Selects unlisted as the default privacy from a single select' do
    visit settings_preferences_posting_defaults_path

    find('#user_settings_attributes_default_privacy option[value="unlisted"]').select_option

    expect(page)
      .to have_no_field('user_settings_attributes_split_default_privacy_discoverable')

    expect { save_changes }
      .to change { user.reload.settings.default_privacy }.to('unlisted')
    expect(page)
      .to have_field('user_settings_attributes_default_privacy', with: 'unlisted')
  end

  def save_changes
    click_on submit_button
  end

  def mark_sensitive_field
    form_label('defaults.setting_default_sensitive')
  end
end
