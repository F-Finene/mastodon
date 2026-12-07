# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Admin::Metrics::Measure::TagUsesMeasure do
  subject { described_class.new(start_at, end_at, params) }

  let!(:tag) { Fabricate(:tag) }

  let(:start_at) { 2.days.ago }
  let(:end_at)   { Time.now.utc }
  let(:params) { ActionController::Parameters.new(id: tag.id) }

  describe '#data' do
    # lalafell.org: 履歴は JST の日付で区切るので、UTC と JST で日付が同じ時刻（UTC 3 時 = JST 12 時）に固定する
    before { travel_to(Time.utc(2026, 12, 7, 3, 0, 0)) }

    context 'with tagged accounts' do
      let(:alice) { Fabricate(:account, domain: 'alice.example') }
      let(:bob) { Fabricate(:account, domain: 'bob.example') }

      before do
        2.times do
          add_tag_history(alice, 3.days.ago)
        end

        3.times do
          add_tag_history(alice, 2.days.ago)
        end

        2.times do
          add_tag_history(alice, 1.day.ago)
          add_tag_history(bob, 1.day.ago)
        end

        add_tag_history(bob)
      end

      it 'returns correct tag_uses counts' do
        expect(subject.data.size)
          .to eq(3)
        expect(subject.data.map(&:symbolize_keys))
          .to contain_exactly(
            include(date: 2.days.ago.midnight.to_time, value: '3'),
            include(date: 1.day.ago.midnight.to_time, value: '4'),
            include(date: 0.days.ago.midnight.to_time, value: '1')
          )
        expect(subject.previous_total)
          .to eq 2
      end

      def add_tag_history(account, at_time = Time.now.utc)
        tag.history.add(account.id, at_time)
      end
    end
  end
end
