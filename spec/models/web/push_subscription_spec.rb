# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Web::PushSubscription do
  subject { described_class.new(data: data) }

  let(:account) { Fabricate(:account) }

  let(:policy) { 'all' }

  let(:data) do
    {
      policy: policy,

      alerts: {
        mention: true,
        reblog: false,
        follow: true,
        follow_request: false,
        favourite: true,
      },
    }
  end

  describe '#pushable?' do
    let(:notification_type) { :mention }
    let(:notification) { Fabricate(:notification, account: account, type: notification_type) }

    %i(mention reblog follow follow_request favourite).each do |type|
      context "when notification is a #{type}" do
        let(:notification_type) { type }

        it 'returns boolean corresponding to alert setting' do
          expect(subject.pushable?(notification)).to eq data[:alerts][type]
        end
      end
    end

    # lalafell.org: reaction は Fedibird の emoji_reaction の名前でも登録できる
    context 'when notification is a reaction' do
      let(:notification) { Fabricate(:notification, account: account, activity: Fabricate(:reaction), type: :reaction) }

      it 'follows either alert name' do
        expect(described_class.new(data: { alerts: { reaction: true } }).pushable?(notification)).to be true
        expect(described_class.new(data: { alerts: { emoji_reaction: true } }).pushable?(notification)).to be true
        expect(described_class.new(data: { alerts: { emoji_reaction: false } })).to_not be_pushable(notification)
        expect(subject).to_not be_pushable(notification)
      end

      it 'stores the alert under the emoji_reaction name' do
        subscription = Fabricate(:web_push_subscription, data: { alerts: { reaction: true, favourite: false } })

        expect(subscription.reload.data['alerts'])
          .to eq('emoji_reaction' => true, 'favourite' => false)
        expect(subscription.pushable?(notification))
          .to be true
      end

      it 'prefers emoji_reaction when both names are given' do
        subscription = Fabricate(:web_push_subscription, data: { alerts: { reaction: true, emoji_reaction: false } })

        expect(subscription.reload.data['alerts'])
          .to eq('emoji_reaction' => false)
      end
    end

    context 'when policy is all' do
      let(:policy) { 'all' }

      it 'returns true' do
        expect(subject.pushable?(notification)).to be true
      end
    end

    context 'when policy is none' do
      let(:policy) { 'none' }

      it 'returns false' do
        expect(subject.pushable?(notification)).to be false
      end
    end

    context 'when policy is followed' do
      let(:policy) { 'followed' }

      context 'when notification is from someone you follow' do
        before do
          account.follow!(notification.from_account)
        end

        it 'returns true' do
          expect(subject.pushable?(notification)).to be true
        end
      end

      context 'when notification is not from someone you follow' do
        it 'returns false' do
          expect(subject.pushable?(notification)).to be false
        end
      end
    end

    context 'when policy is follower' do
      let(:policy) { 'follower' }

      context 'when notification is from someone who follows you' do
        before do
          notification.from_account.follow!(account)
        end

        it 'returns true' do
          expect(subject.pushable?(notification)).to be true
        end
      end

      context 'when notification is not from someone who follows you' do
        it 'returns false' do
          expect(subject.pushable?(notification)).to be false
        end
      end
    end
  end

  describe 'Delegations' do
    it { is_expected.to delegate_method(:token).to(:access_token).with_prefix(:associated_access) }
  end
end
