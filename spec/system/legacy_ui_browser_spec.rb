# frozen_string_literal: true

require 'rails_helper'

# lalafell.org: 旧 UI（4.7.7 のウェブ画面）が 5.0 のサーバーで実際に動くかをブラウザで確かめる
# 上流の CI と同じく LOCAL_DOMAIN=localhost:3000 LOCAL_HTTPS=false で `--tag js --tag streaming` を付けて流す
RSpec.describe 'Legacy web UI in the browser', :inline_jobs, :js, :streaming do
  include ProfileStories

  let(:email)               { 'test@example.com' }
  let(:password)            { 'password' }
  let(:confirmed_at)        { Time.zone.now }
  let(:finished_onboarding) { true }
  let(:status_text) { 'Posted from the legacy web UI' }

  # 旧 UI の文言は 5.0 の en.json ではなく、取り込んだ 4.7.7 の en.json にある
  let(:legacy_translations) { JSON.parse(Rails.root.join('app', 'javascript', 'legacy', 'mastodon', 'locales', 'en.json').read) }

  before do
    as_a_registered_user
    bob.settings['web.legacy_ui'] = true
    bob.save!

    visit new_user_session_path
    fill_in_auth_details(email, password)
  end

  it 'renders the home timeline and can post a status' do
    expect(page)
      .to have_css('.app-holder .columns-area')
      .and have_css('script[src*="/packs/legacy/application-"]', visible: :all)

    fill_in legacy_translations['compose_form.placeholder'], with: status_text
    within('.compose-form') do
      click_on legacy_translations['compose_form.publish']
    end

    expect(page)
      .to have_css('article[data-id]', text: status_text)

    # 詳細の数の行にリアクションの数（リアクションした人の一覧へのリンク）
    find('article[data-id]', text: status_text).find('a.status__relative-time').click
    expect(page)
      .to have_link('0 reactions', href: %r{/reactions\z})
  end
end
