# frozen_string_literal: true

require 'rails_helper'

RSpec.describe ActivityPub::Activity::EmojiReact do
  let(:sender)    { Fabricate(:account) }
  let(:recipient) { Fabricate(:account) }
  let(:status)    { Fabricate(:status, account: recipient) }

  let(:json) do
    {
      '@context': 'https://www.w3.org/ns/activitystreams',
      id: 'foo',
      type: 'EmojiReact',
      content: '✋',
      actor: ActivityPub::TagManager.instance.uri_for(sender),
      object: ActivityPub::TagManager.instance.uri_for(status),
    }.with_indifferent_access
  end

  describe '#perform' do
    subject { described_class.new(json, sender) }

    before do
      subject.perform
    end

    it 'creates a reaction from sender to status' do
      expect(sender.reacted?(status)).to be true
    end
  end

  # lalafell.org: Misskey と同じく、Like の _misskey_reaction を content より優先して読む
  describe 'receiving a Misskey style Like' do
    subject { ActivityPub::Activity.factory(json, sender) }

    let(:json) do
      {
        '@context': 'https://www.w3.org/ns/activitystreams',
        id: 'foo',
        type: 'Like',
        _misskey_reaction: '🎉',
        actor: ActivityPub::TagManager.instance.uri_for(sender),
        object: ActivityPub::TagManager.instance.uri_for(status),
      }.with_indifferent_access
    end

    it 'creates a reaction with the _misskey_reaction emoji' do
      subject.perform
      expect(status.reactions.find_by(account: sender)&.name).to eq '🎉'
    end
  end
end
