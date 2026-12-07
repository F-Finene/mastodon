# frozen_string_literal: true

require 'rails_helper'

# lalafell.org: 絵文字リアクションは Misskey と同じ形（Like + content + _misskey_reaction + tag 配列）で送る
RSpec.describe ActivityPub::EmojiReactSerializer do
  subject { serialized_record_json(reaction, described_class, adapter: ActivityPub::Adapter) }

  let(:tag_manager) { ActivityPub::TagManager.instance }

  context 'with a unicode emoji' do
    let(:reaction) { Fabricate(:reaction, name: '👍') }

    it 'serializes to a Like with content and _misskey_reaction' do
      expect(subject).to include({
        'id' => "#{tag_manager.uri_for(reaction.account)}#emoji_reacts/#{reaction.id}",
        'type' => 'Like',
        'actor' => tag_manager.uri_for(reaction.account),
        'object' => tag_manager.uri_for(reaction.status),
        'content' => '👍',
        '_misskey_reaction' => '👍',
      })
      expect(subject).to_not have_key('tag')
    end
  end

  context 'with a custom emoji' do
    let(:custom_emoji) { Fabricate(:custom_emoji, shortcode: 'coolcat') }
    let(:reaction) { Fabricate(:reaction, name: 'coolcat', custom_emoji: custom_emoji) }

    it 'serializes the emoji as an array of tags' do
      expect(subject).to include({
        'type' => 'Like',
        'content' => ':coolcat:',
        '_misskey_reaction' => ':coolcat:',
      })
      expect(subject['tag']).to be_an(Array)
      expect(subject['tag'].first).to include('type' => 'Emoji', 'name' => ':coolcat:')
    end
  end
end
