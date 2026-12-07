# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Reaction do
  let(:account) { Fabricate(:account) }

  context 'when status is a reblog' do
    let(:reblog) { Fabricate(:status, reblog: nil) }
    let(:status) { Fabricate(:status, reblog: reblog) }

    it 'invalidates if the reblogged status is already a reaction' do
      described_class.create!(account: account, status: reblog, name: '✋')
      expect(described_class.new(account: account, status: status, name: '✋').valid?).to be false
    end

    it 'replaces status with the reblogged one if it is a reblog' do
      reaction = described_class.create!(account: account, status: status, name: '✋')
      expect(reaction.status).to eq reblog
    end
  end

  context 'when status is not a reblog' do
    let(:status) { Fabricate(:status, reblog: nil) }

    it 'saves with the specified status' do
      reaction = described_class.create!(account: account, status: status, name: '✋')
      expect(reaction.status).to eq status
    end
  end

  # lalafell.org: ストリーミングの emoji_reaction
  describe 'publishing to streaming' do
    let(:status) { Fabricate(:status) }

    it 'queues a publish when created and destroyed' do
      reaction = described_class.create!(account: account, status: status, name: '✋')
      expect(PublishEmojiReactionWorker).to have_enqueued_sidekiq_job(status.id, '✋', nil)

      Sidekiq::Worker.clear_all
      reaction.destroy!
      expect(PublishEmojiReactionWorker).to have_enqueued_sidekiq_job(status.id, '✋', nil)
    end

    it 'does not queue when the admin switch is off' do
      Setting.reaction_streaming = false
      described_class.create!(account: account, status: status, name: '✋')

      expect(PublishEmojiReactionWorker).to_not have_enqueued_sidekiq_job
    end

    it 'does not queue for silenced accounts' do
      account.silence!
      described_class.create!(account: account, status: status, name: '✋')

      expect(PublishEmojiReactionWorker).to_not have_enqueued_sidekiq_job
    end
  end
end
