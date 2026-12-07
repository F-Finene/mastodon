# frozen_string_literal: true

# lalafell.org: 絵文字リアクションは Misskey と同じ形で送る。
#
#   { type: 'Like', content: '👍' または ':shortcode:', _misskey_reaction: 同じ値,
#     tag: [Emoji]（カスタム絵文字のときだけ。配列で送る） }
#
# - type を EmojiReact ではなく Like にするのは、素の Mastodon でもふぁぼとして残るため
#   （EmojiReact は捨てられる）。Misskey・Fedibird・onsen はどれも content 付きの Like を
#   リアクションとして受ける
# - tag を配列にするのは、2024-11〜2025-06 の Fedibird が Array(Hash) で単体の tag を崩して
#   受け取れなかったため（本番 2025-01-12 の修正の引き継ぎ）
class ActivityPub::EmojiReactSerializer < ActivityPub::Serializer
  attributes :id, :type, :actor, :content
  attribute :virtual_object, key: :object
  attribute :misskey_reaction, key: :_misskey_reaction

  has_many :virtual_tags, key: :tag, serializer: ActivityPub::EmojiSerializer, if: -> { object.custom_emoji.present? }

  def id
    [ActivityPub::TagManager.instance.uri_for(object.account), '#emoji_reacts/', object.id].join
  end

  def type
    'Like'
  end

  def actor
    ActivityPub::TagManager.instance.uri_for(object.account)
  end

  def virtual_object
    ActivityPub::TagManager.instance.uri_for(object.status)
  end

  def content
    object.custom_emoji.present? ? ":#{object.name}:" : object.name
  end

  def misskey_reaction
    content
  end

  def virtual_tags
    [object.custom_emoji]
  end
end
