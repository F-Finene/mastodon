# frozen_string_literal: true

class StatusReactionValidator < ActiveModel::Validator
  SUPPORTED_EMOJIS = JSON.load_file(Rails.root.join('app', 'javascript', 'mastodon', 'features', 'emoji', 'emoji_map.json').to_s).keys.freeze

  # lalafell.org: 上限は管理画面の設定（当面は Fedibird に合わせて 20）。
  # 1 投稿に付く絵文字の種類は reaction_max_per_status、1 人が 1 投稿に付けられる数は reaction_max_per_account。
  # どちらも /api/v1/instance の configuration.emoji_reactions で返す。
  def self.max_per_status
    Setting.reaction_max_per_status.to_i
  end

  def self.max_per_account
    Setting.reaction_max_per_account.to_i
  end

  # lalafell.org: うちのユーザがリモートの絵文字でリアクションできる条件。
  # 当面は Fedibird と同じく「その投稿に既に付いているリモート絵文字だけ」（他の人のリアクションのコピー）。
  # onsen のように「サーバに保存済みなら何でも」にする場合は、ここだけを変える。
  def self.remote_emoji_usable?(status, custom_emoji)
    custom_emoji.nil? || custom_emoji.local? || status.reactions.exists?(custom_emoji_id: custom_emoji.id)
  end

  def validate(reaction)
    return if reaction.name.blank?

    reaction.errors.add(:name, I18n.t('reactions.errors.unrecognized_emoji')) if reaction.custom_emoji_id.blank? && !unicode_emoji?(reaction.name)
    reaction.errors.add(:base, I18n.t('reactions.errors.limit_reached')) if new_reaction?(reaction) && limit_reached?(reaction)

    return unless reaction.new_record?

    reaction.errors.add(:base, I18n.t('reactions.errors.limit_per_account_reached', max: self.class.max_per_account)) if limit_per_account_reached?(reaction)
    reaction.errors.add(:name, I18n.t('reactions.errors.remote_emoji_unavailable')) if reaction.account&.local? && !self.class.remote_emoji_usable?(reaction.status, reaction.custom_emoji)
  end

  private

  def unicode_emoji?(name)
    SUPPORTED_EMOJIS.include?(name)
  end

  # 絵文字の種類は名前とカスタム絵文字の組で数える（同じ名前で別のサーバの絵文字は別の種類）
  def new_reaction?(reaction)
    !reaction.status.reactions.exists?(name: reaction.name, custom_emoji_id: reaction.custom_emoji_id)
  end

  def limit_reached?(reaction)
    reaction.status.reactions.distinct.pluck(:name, :custom_emoji_id).size >= self.class.max_per_status
  end

  def limit_per_account_reached?(reaction)
    reaction.status.reactions.where(account_id: reaction.account_id).count >= self.class.max_per_account
  end
end
