# frozen_string_literal: true

class ReactionService < BaseService
  include Authorization
  include Payloadable

  # Favourite a status and notify remote user
  # @param [Account] account
  # @param [Status] status
  # @param [name] unicode emoji or custom emoji shortcode
  # @return [StatusReaction]
  def call(account, status, name)
    authorize_with account, status, :favourite?

    # lalafell.org: name:'shortcode@domain' は保存時に shortcode だけになるので find_by(name:) では見つからない
    reaction = Reaction.find_by_name(account, status.reblog? ? status.reblog_of_id : status.id, name)

    return reaction unless reaction.nil?

    reaction = Reaction.create!(account: account, status: status, name: name)

    Trends.statuses.register(status)

    create_notification(account, reaction)
    bump_potential_friendship(account, status)

    reaction
  end

  private

  def create_notification(current_account, reaction)
    status = reaction.status

    LocalNotificationWorker.perform_async(status.account_id, reaction.id, 'Reaction', 'reaction') if status.account.local?
    ActivityPub::ReactionsDistributionWorker.perform_async(build_json(reaction), current_account.id, status.account.shared_inbox_url)
  end

  def bump_potential_friendship(account, status)
    return if account.following?(status.account_id)

    ActivityTracker.increment('activity:interactions')
  end

  def build_json(reaction)
    serialize_payload(reaction, ActivityPub::EmojiReactSerializer).to_json
  end
end
