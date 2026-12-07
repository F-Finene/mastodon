# frozen_string_literal: true

# lalafell.org: Status の emoji_reactions（Fedibird 互換）。
# reactions（onsen の Web UI 用）と違い users を埋め込まず、account_ids だけを返す。
class REST::GroupedEmojiReactionSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :name, :count, :account_ids

  attribute :me, if: :current_user?
  attribute :url, if: :custom_emoji?
  attribute :static_url, if: :custom_emoji?
  attribute :domain, if: :custom_emoji?

  def count
    object.respond_to?(:count) ? object.count : 0
  end

  def account_ids
    object.respond_to?(:account_ids) ? Array(object.account_ids).map(&:to_s) : []
  end

  def current_user?
    !current_user.nil?
  end

  def custom_emoji?
    object.custom_emoji.present?
  end

  def url
    full_asset_url(object.custom_emoji.image.url)
  end

  def static_url
    full_asset_url(object.custom_emoji.image.url(:static))
  end

  def domain
    object.custom_emoji.domain
  end
end
