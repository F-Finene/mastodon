# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Web::NotificationSerializer do
  subject do
    I18n.with_locale(:ja) do
      serialized_record_json(notification, described_class, options: { scope: subscription, scope_name: :current_push_subscription })
    end
  end

  let(:user) { Fabricate(:user) }
  let(:subscription) { Fabricate(:web_push_subscription, user: user) }
  let(:from_account) { Fabricate(:account, display_name: 'アリス') }
  let(:status) { Fabricate(:status, account: user.account, text: 'こんにちは') }

  # lalafell.org: 絵文字リアクションは Fedibird と同じ種別名で、どの絵文字かを見出しに入れる
  context 'when notification is an emoji reaction' do
    let(:notification) { Fabricate(:notification, account: user.account, from_account: from_account, type: :reaction, activity: reaction) }

    context 'with a unicode emoji' do
      let(:reaction) { Fabricate(:reaction, account: from_account, status: status, name: '👍') }

      it 'uses the Fedibird type name and shows the emoji in the title' do
        expect(subject)
          .to include(
            'notification_type' => 'emoji_reaction',
            'title' => 'アリスさんが 👍 でリアクションしました',
            'body' => 'こんにちは'
          )
      end
    end

    context 'with a custom emoji' do
      let!(:custom_emoji) { Fabricate(:custom_emoji, shortcode: 'blobcat') }
      let(:reaction) { Fabricate(:reaction, account: from_account, status: status, name: custom_emoji.shortcode) }

      it 'shows the shortcode in the title' do
        expect(subject)
          .to include('title' => 'アリスさんが :blobcat: でリアクションしました')
      end
    end
  end

  context 'when notification is a favourite' do
    let(:notification) { Fabricate(:notification, account: user.account, from_account: from_account, type: :favourite, activity: Fabricate(:favourite, account: from_account, status: status)) }

    it 'keeps the upstream title' do
      expect(subject)
        .to include('notification_type' => 'favourite', 'title' => I18n.t('notification_mailer.favourite.subject', name: 'アリス', locale: :ja))
    end
  end
end
