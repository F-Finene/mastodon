# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Admin::Settings::Discovery' do
  let(:admin_user) { Fabricate(:admin_user) }

  before { sign_in(admin_user) }

  it 'Saves changes to discovery settings' do
    visit admin_settings_discovery_path
    expect(page)
      .to have_title(I18n.t('admin.settings.discovery.title'))

    check trends_box

    click_on submit_button

    expect(page)
      .to have_text(success_message)
  end

  # lalafell.org: 絵文字リアクションの上限は管理画面で変えられる
  it 'Saves changes to emoji reaction limits' do
    visit admin_settings_discovery_path

    fill_in form_label('form_admin_settings.reaction_max_per_status'), with: '30'
    fill_in form_label('form_admin_settings.reaction_max_per_account'), with: '5'
    uncheck form_label('form_admin_settings.reaction_streaming')

    expect { click_on submit_button }
      .to change { Setting.reaction_max_per_status.to_i }.from(20).to(30)
      .and change { Setting.reaction_max_per_account.to_i }.from(20).to(5)
      .and change(Setting, :reaction_streaming).from(true).to(false)
    expect(page)
      .to have_text(success_message)
  end

  it 'Rejects a limit below one' do
    visit admin_settings_discovery_path

    fill_in form_label('form_admin_settings.reaction_max_per_status'), with: '0'

    expect { click_on submit_button }
      .to_not(change { Setting.reaction_max_per_status.to_i })
  end

  # lalafell.org: 添付ファイルの上限（投稿・受信）も管理画面で変えられる
  it 'Saves changes to media attachment limits' do
    visit admin_settings_discovery_path

    fill_in form_label('form_admin_settings.media_attachments_max'), with: '8'
    fill_in form_label('form_admin_settings.remote_media_attachments_max'), with: '30'

    expect { click_on submit_button }
      .to change(Status, :media_attachments_limit).from(20).to(8)
      .and change(Status, :remote_media_attachments_limit).from(20).to(30)
    expect(page)
      .to have_text(success_message)
  end

  it 'Rejects a media attachment limit above the hard maximum' do
    visit admin_settings_discovery_path

    fill_in form_label('form_admin_settings.media_attachments_max'), with: (Status::MEDIA_ATTACHMENTS_MAX + 1).to_s

    expect { click_on submit_button }
      .to_not(change { Setting.media_attachments_max.to_i })
  end

  def trends_box
    form_label 'form_admin_settings.trends'
  end
end
