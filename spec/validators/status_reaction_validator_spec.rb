# frozen_string_literal: true

require 'rails_helper'

# lalafell.org: 絵文字リアクションの上限（管理画面の設定）とリモート絵文字の条件
RSpec.describe StatusReactionValidator do
  let(:status) { Fabricate(:status) }
  let(:account) { Fabricate(:account) }

  def react(name, by: Fabricate(:account), on: status)
    Fabricate(:reaction, account: by, status: on, name:)
  end

  context 'when not a valid unicode emoji' do
    subject { Fabricate.build(:reaction, status:, account:) }

    it { is_expected.to_not allow_value('F').for(:name).with_message(I18n.t('reactions.errors.unrecognized_emoji')) }
  end

  describe 'different reactions on a status' do
    before do
      Setting.reaction_max_per_status = 2
      react('🐘')
      react('❤️')
    end

    it 'rejects a new kind once the limit is reached' do
      reaction = Fabricate.build(:reaction, status:, account:, name: '👍')

      expect(reaction).to_not be_valid
      expect(reaction.errors[:base]).to include(I18n.t('reactions.errors.limit_reached'))
    end

    it 'allows a kind already on the status' do
      expect(Fabricate.build(:reaction, status:, account:, name: '❤️')).to be_valid
    end

    it 'follows the setting when it is raised' do
      Setting.reaction_max_per_status = 3

      expect(Fabricate.build(:reaction, status:, account:, name: '👍')).to be_valid
    end

    it 'counts a remote emoji with the same shortcode as a different kind' do
      Setting.reaction_max_per_status = 3
      Fabricate(:custom_emoji, shortcode: 'blob')
      remote_emoji = Fabricate(:custom_emoji, shortcode: 'blob', domain: 'example.com')
      react('blob')

      reaction = Fabricate.build(:reaction, status:, account: Fabricate(:account, domain: 'example.com'), name: 'blob@example.com')

      expect(reaction).to_not be_valid
      expect(reaction.custom_emoji).to eq remote_emoji
    end
  end

  describe 'reactions per account on a status' do
    before do
      Setting.reaction_max_per_account = 2
      react('🐘', by: account)
      react('❤️', by: account)
    end

    it 'rejects a reaction beyond the limit' do
      reaction = Fabricate.build(:reaction, status:, account:, name: '👍')

      expect(reaction).to_not be_valid
      expect(reaction.errors[:base]).to include(I18n.t('reactions.errors.limit_per_account_reached', max: 2))
    end

    it 'does not count reactions on other statuses' do
      expect(Fabricate.build(:reaction, status: Fabricate(:status), account:, name: '👍')).to be_valid
    end

    it 'does not affect other accounts' do
      expect(Fabricate.build(:reaction, status:, name: '👍')).to be_valid
    end
  end

  describe 'remote custom emoji' do
    let!(:remote_emoji) { Fabricate(:custom_emoji, shortcode: 'remote', domain: 'example.com') }

    context 'when a local account uses one nobody has reacted with' do
      subject(:reaction) { Fabricate.build(:reaction, status:, account:, name: 'remote@example.com') }

      it 'is rejected' do
        expect(reaction).to_not be_valid
        expect(reaction.errors[:name]).to include(I18n.t('reactions.errors.remote_emoji_unavailable'))
      end
    end

    context 'when a local account copies one already on the status' do
      before { Fabricate(:reaction, status:, account: Fabricate(:account, domain: 'example.com'), name: 'remote@example.com') }

      it 'is allowed' do
        expect(Fabricate.build(:reaction, status:, account:, name: 'remote@example.com')).to be_valid
      end
    end

    context 'when a remote account uses one' do
      it 'is allowed' do
        expect(Fabricate.build(:reaction, status:, account: Fabricate(:account, domain: 'example.com'), name: 'remote@example.com')).to be_valid
      end
    end

    it 'keeps the rule in one place' do
      expect(described_class.remote_emoji_usable?(status, remote_emoji)).to be false
      expect(described_class.remote_emoji_usable?(status, Fabricate(:custom_emoji))).to be true
      expect(described_class.remote_emoji_usable?(status, nil)).to be true
    end
  end
end
