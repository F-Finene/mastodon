# frozen_string_literal: true

# == Schema Information
#
# Table name: status_trends
#
#  id         :bigint(8)        not null, primary key
#  allowed    :boolean          default(FALSE), not null
#  language   :string
#  rank       :integer          default(0), not null
#  score      :float            default(0.0), not null
#  account_id :bigint(8)        not null
#  status_id  :bigint(8)        not null
#

class StatusTrend < ApplicationRecord
  include RankedTrend

  belongs_to :status
  belongs_to :account

  # lalafell.org: 同じアカウントの投稿も複数載せる（上流は 1 アカウントにつき最高スコアの 1 件だけ）
  scope :allowed, -> { where(allowed: true) }
end
