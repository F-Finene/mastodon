# frozen_string_literal: true

# lalafell.org: Fedibird 互換の GET /api/v1/statuses/:id/emoji_reactioned_by。
# reacted_by（onsen、アカウントの配列で Web UI が使う）と違い、リアクション 1 件ずつに
# 絵文字とアカウントを付けて返す（本番 4.1 の reacted_by と同じ形）。
class Api::V1::Statuses::EmojiReactionedByController < Api::BaseController
  include Authorization

  before_action -> { authorize_if_got_token! :read, :'read:favourites' }
  before_action :set_status
  after_action :insert_pagination_headers

  def index
    @reactions = load_reactions
    render json: @reactions, each_serializer: REST::EmojiReactionAccountSerializer
  end

  private

  def load_reactions
    scope = @status.reactions.joins(:account).merge(Account.without_suspended).includes(:custom_emoji, account: :account_stat)
    scope = scope.where.not(account_id: current_account.excluded_from_timeline_account_ids) unless current_account.nil?
    scope.paginate_by_max_id(limit_param(DEFAULT_ACCOUNTS_LIMIT), params[:max_id], params[:since_id]).to_a
  end

  def insert_pagination_headers
    set_pagination_headers(next_path, prev_path)
  end

  def next_path
    api_v1_status_emoji_reactioned_by_index_url pagination_params(max_id: @reactions.last.id) if records_continue?
  end

  def prev_path
    api_v1_status_emoji_reactioned_by_index_url pagination_params(since_id: @reactions.first.id) unless @reactions.empty?
  end

  def records_continue?
    @reactions.size == limit_param(DEFAULT_ACCOUNTS_LIMIT)
  end

  def set_status
    @status = Status.find(params[:status_id])
    authorize @status, :show?
  rescue Mastodon::NotPermittedError
    not_found
  end

  def pagination_params(core_params)
    params.slice(:limit).permit(:limit).merge(core_params)
  end
end
