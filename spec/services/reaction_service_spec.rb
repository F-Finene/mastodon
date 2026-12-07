# frozen_string_literal: true

require 'rails_helper'

RSpec.describe ReactionService do
  subject { described_class.new }

  let(:sender) { Fabricate(:account, username: 'alice') }
  let(:status) { Fabricate(:status) }

  it 'creates a reaction' do
    expect { subject.call(sender, status, '👍') }
      .to change { sender.reactions.where(status:, name: '👍').count }.from(0).to(1)
  end

  it 'returns the existing reaction when pressed twice' do
    first = subject.call(sender, status, '👍')

    expect(subject.call(sender, status, '👍')).to eq first
  end

  # lalafell.org: 'shortcode@domain' は shortcode だけで保存されるので、2 回目も既存のものを返すこと
  it 'returns the existing reaction for a remote custom emoji' do
    Fabricate(:custom_emoji, shortcode: 'remote', domain: 'example.com')
    Fabricate(:reaction, status:, account: Fabricate(:account, domain: 'example.com'), name: 'remote@example.com')
    first = subject.call(sender, status, 'remote@example.com')

    expect(subject.call(sender, status, 'remote@example.com')).to eq first
  end
end
