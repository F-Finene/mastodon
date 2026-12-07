# frozen_string_literal: true

# lalafell.org: 絵文字リアクションの増減をストリーミングに流す（Fedibird の emoji_reaction イベント）。
#
# payload はその絵文字 1 種類の集計（Status#reactions の 1 件と同じ形: name / count / url /
# static_url / domain / users）に account_ids と status_id を足したもの。
# Fedibird 互換のクライアントは account_ids、うちの Web UI は users を使う。count が 0 なら外れた。
#
# 送り先は、その投稿を見られるローカルのアカウントのうち user ストリームを開いていて、
# 自分の設定で止めていない人（範囲は Fedibird の PublishScope と同じ + 投稿者）。
# 管理画面の reaction_streaming で全体を止められる。
class PublishEmojiReactionWorker
  include Sidekiq::Worker
  include Redisable

  # 続けて付いたときは、まだ実行されていない同じ絵文字のジョブ 1 つにまとめる（実行時点の集計を送るので取りこぼさない）
  sidekiq_options lock: :until_executing

  def perform(status_id, name, custom_emoji_id = nil)
    return unless Setting.reaction_streaming

    @status = Status.find(status_id)
    @name = name
    @custom_emoji_id = custom_emoji_id

    recipients.find_each do |account|
      next unless redis.exists?("subscribed:timeline:#{account.id}")
      next unless account.user.settings['emoji_reaction_streaming']

      redis.publish("timeline:#{account.id}", payload_json)
    end
  rescue ActiveRecord::RecordNotFound
    true
  end

  private

  def recipients
    scope = Account.local.joins(:user).merge(User.signed_in_recently).includes(:user)

    case @status.visibility
    when 'public', 'unlisted'
      scope
    when 'private'
      scope.where(id: @status.account.followers.local.select(:id)).or(scope.where(id: involved_account_ids))
    else
      scope.where(id: involved_account_ids)
    end
  end

  def involved_account_ids
    [@status.account_id, *@status.mentions.pluck(:account_id)]
  end

  def payload_json
    @payload_json ||= { event: :emoji_reaction, payload: payload }.to_json
  end

  def payload
    group = @status.reactions_hash.find { |reaction| reaction.name == @name && reaction.custom_emoji_id == @custom_emoji_id }

    if group.nil?
      group = Reaction.new(name: @name, custom_emoji_id: @custom_emoji_id)
      group.define_singleton_method(:count) { 0 }
      group.define_singleton_method(:account_ids) { [] }
    end

    rendered = ActiveModelSerializers::SerializableResource.new(group, serializer: REST::StatusReactionSerializer, scope: nil, scope_name: :current_user).as_json
    rendered.merge(
      account_ids: Array(group.account_ids).map(&:to_s),
      status_id: @status.id.to_s
    )
  end
end
