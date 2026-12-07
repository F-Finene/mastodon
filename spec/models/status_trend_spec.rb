# frozen_string_literal: true

require 'rails_helper'

RSpec.describe StatusTrend do
  it_behaves_like 'RankedTrend'

  describe 'Associations' do
    it { is_expected.to belong_to(:account).required }
    it { is_expected.to belong_to(:status).required }
  end

  describe 'Scopes' do
    describe '.allowed' do
      context 'with multiple trends per account' do
        let(:account) { Fabricate :account }
        let!(:allowed_high_score) { Fabricate :status_trend, allowed: true, score: 10, account: }

        before do
          Fabricate :status_trend, allowed: false, score: 25
          Fabricate :status_trend, allowed: true, score: 2, account:
        end

        # lalafell.org: 上流は 1 アカウント 1 件（最高スコアだけ）に絞るが、本番 4.1 からその絞り込みを外している
        it 'returns every allowed record, not only the highest score per account' do
          expect(described_class.allowed)
            .to contain_exactly(allowed_high_score, have_attributes(score: 2, account:))
        end
      end
    end
  end
end
