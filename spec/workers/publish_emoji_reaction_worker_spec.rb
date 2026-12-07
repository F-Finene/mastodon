# frozen_string_literal: true

require 'rails_helper'

# lalafell.org: ストリーミングの emoji_reaction（Fedibird 互換 + Web UI 用の users）
RSpec.describe PublishEmojiReactionWorker do
  subject { described_class.new }

  let(:author) { Fabricate(:user).account }
  let(:viewer) { Fabricate(:user).account }
  let(:status) { Fabricate(:status, account: author) }
  let(:reactor) { Fabricate(:account) }
  let(:published) { {} }

  def stream_open!(*accounts)
    accounts.each { |account| redis.set("subscribed:timeline:#{account.id}", '1') }
  end

  def published_to(account)
    published["timeline:#{account.id}"]
  end

  before do
    allow(redis).to receive(:publish) { |channel, json| published[channel] = JSON.parse(json) }
    [author, viewer].each { |account| account.user.update!(current_sign_in_at: 1.hour.ago) }
  end

  it 'sends the grouped reaction with account_ids, users and status_id' do
    Fabricate(:reaction, status:, account: reactor, name: '👍')
    stream_open!(viewer)

    subject.perform(status.id, '👍')

    expect(published_to(viewer)).to include(
      'event' => 'emoji_reaction',
      'payload' => include(
        'name' => '👍',
        'count' => 1,
        'account_ids' => [reactor.id.to_s],
        'status_id' => status.id.to_s,
        'users' => [include('id' => reactor.id.to_s)]
      )
    )
  end

  it 'sends count 0 when the last one was removed' do
    custom_emoji = Fabricate(:custom_emoji, shortcode: 'blob')
    stream_open!(viewer)

    subject.perform(status.id, 'blob', custom_emoji.id)

    expect(published_to(viewer)['payload']).to include('name' => 'blob', 'count' => 0, 'account_ids' => [], 'users' => [], 'url' => a_string_including('http'))
  end

  it 'skips accounts without an open stream' do
    Fabricate(:reaction, status:, account: reactor, name: '👍')

    subject.perform(status.id, '👍')

    expect(redis).to_not have_received(:publish)
  end

  it 'skips users who turned it off' do
    Fabricate(:reaction, status:, account: reactor, name: '👍')
    viewer.user.settings['emoji_reaction_streaming'] = false
    viewer.user.save!
    stream_open!(viewer, author)

    subject.perform(status.id, '👍')

    expect(redis).to_not have_received(:publish).with("timeline:#{viewer.id}", anything)
    expect(redis).to have_received(:publish).with("timeline:#{author.id}", anything)
  end

  it 'does nothing when the admin switch is off' do
    Setting.reaction_streaming = false
    Fabricate(:reaction, status:, account: reactor, name: '👍')
    stream_open!(viewer)

    subject.perform(status.id, '👍')

    expect(redis).to_not have_received(:publish)
  end

  context 'with a followers-only status' do
    let(:status) { Fabricate(:status, account: author, visibility: :private) }
    let(:follower) { Fabricate(:user, current_sign_in_at: 1.hour.ago).account }

    it 'sends only to people who can see it' do
      follower.follow!(author)
      Fabricate(:reaction, status:, account: follower, name: '👍')
      stream_open!(viewer, follower, author)

      subject.perform(status.id, '👍')

      expect(redis).to have_received(:publish).with("timeline:#{follower.id}", anything)
      expect(redis).to have_received(:publish).with("timeline:#{author.id}", anything)
      expect(redis).to_not have_received(:publish).with("timeline:#{viewer.id}", anything)
    end
  end

  it 'ignores a deleted status' do
    expect { subject.perform(-1, '👍') }.to_not raise_error
  end
end
