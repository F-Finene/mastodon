# frozen_string_literal: true

# lalafell.org: emoji_reactioned_by の 1 件（Fedibird / 本番 4.1 と同じ形）
class REST::EmojiReactionAccountSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :name

  attribute :url, if: :custom_emoji?
  attribute :static_url, if: :custom_emoji?
  attribute :domain, if: :custom_emoji?

  belongs_to :account, serializer: REST::AccountSerializer

  def id
    object.id.to_s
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

  def custom_emoji?
    object.custom_emoji.present?
  end
end
