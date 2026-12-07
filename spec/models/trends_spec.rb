# frozen_string_literal: true

require 'rails_helper'

# lalafell.org: トレンドの「1 日」は JST の 0 時で区切る
RSpec.describe Trends do
  describe '.beginning_of_day' do
    it 'returns JST midnight for a time given in UTC' do
      time = Time.utc(2026, 12, 8, 15, 30) # JST では 12-09 00:30

      expect(described_class.beginning_of_day(time)).to eq Time.utc(2026, 12, 8, 15, 0)
    end

    it 'returns JST midnight of the date for a Date' do
      expect(described_class.beginning_of_day(Date.new(2026, 12, 9))).to eq Time.utc(2026, 12, 8, 15, 0)
    end
  end

  describe Trends::History do
    subject(:history) { described_class.new('tags', 1) }

    it 'counts a use at 00:30 JST on the JST date' do
      history.add(1, Time.utc(2026, 12, 8, 15, 30))

      expect(history.get(Date.new(2026, 12, 9)).uses).to eq 1
      expect(history.get(Date.new(2026, 12, 8)).uses).to eq 0
      expect(history.aggregate(Date.new(2026, 12, 9)..Date.new(2026, 12, 9)).uses).to eq 1
    end
  end
end
