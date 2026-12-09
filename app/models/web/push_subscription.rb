# frozen_string_literal: true

# == Schema Information
#
# Table name: web_push_subscriptions
#
#  id              :bigint(8)        not null, primary key
#  data            :json
#  endpoint        :string           not null
#  key_auth        :string           not null
#  key_p256dh      :string           not null
#  standard        :boolean          default(FALSE), not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  access_token_id :bigint(8)        not null
#  user_id         :bigint(8)        not null
#

class Web::PushSubscription < ApplicationRecord
  belongs_to :user
  belongs_to :access_token, class_name: 'Doorkeeper::AccessToken'

  has_one :session_activation, foreign_key: 'web_push_subscription_id', inverse_of: :web_push_subscription, dependent: nil

  validates :endpoint, presence: true, url: true
  validates :key_p256dh, presence: true
  validates :key_auth, presence: true

  validates_with WebPushKeyValidator

  # lalafell.org: 絵文字リアクションの通知設定は Fedibird と同じ emoji_reaction の名前で持つ。
  # 内部の通知の種別名（reaction）で来たものも、ここで emoji_reaction に寄せる
  before_validation :normalize_reaction_alert

  delegate :locale, to: :user
  delegate :token, to: :access_token, prefix: :associated_access

  generates_token_for :unsubscribe, expires_in: Web::PushNotificationWorker::TTL

  def pushable?(notification)
    policy_allows_notification?(notification) && alert_enabled_for_notification_type?(notification)
  end

  class << self
    def unsubscribe_for(application_id, resource_owner)
      access_token_ids = Doorkeeper::AccessToken.where(application_id: application_id, resource_owner_id: resource_owner.id).not_revoked.pluck(:id)
      where(access_token_id: access_token_ids).delete_all
    end
  end

  private

  def alert_enabled_for_notification_type?(notification)
    # lalafell.org: 設定は emoji_reaction の名前で持つ（寄せる前の古い行は reaction を見る）
    if notification.type == :reaction
      value = data&.dig('alerts', 'emoji_reaction')
      value = data&.dig('alerts', 'reaction') if value.nil?
      return truthy?(value)
    end

    truthy?(data&.dig('alerts', notification.type.to_s))
  end

  def policy_allows_notification?(notification)
    case data&.dig('policy')
    when nil, 'all'
      true
    when 'none'
      false
    when 'followed'
      notification.account.following?(notification.from_account)
    when 'follower'
      notification.from_account.following?(notification.account)
    end
  end

  def normalize_reaction_alert
    return unless data.is_a?(Hash)

    normalized = data.deep_stringify_keys
    alerts = normalized['alerts']
    return unless alerts.is_a?(Hash) && alerts.key?('reaction')

    # 両方あるとき（Web の画面は読み込んだ設定をそのまま送り返す）は、トグルの値の emoji_reaction を採る
    reaction = alerts.delete('reaction')
    alerts['emoji_reaction'] = reaction unless alerts.key?('emoji_reaction')
    self.data = normalized
  end

  def truthy?(val)
    ActiveModel::Type::Boolean.new.cast(val)
  end
end
