# frozen_string_literal: true

module Trends
  # lalafell.org: トレンドとタグ利用数の「1 日」を JST の 0 時で区切る。
  # アプリ全体の config.time_zone は UTC のまま（Tokyo にすると API の日時に +09:00 が付き、
  # Z を前提にした一部のクライアントがパースに失敗したため 2025-05 に外した）。
  # 日の区切りが要る処理は、ここを通して JST を明示する。
  TIME_ZONE = ActiveSupport::TimeZone['Asia/Tokyo']

  # @param [Date, Time, ActiveSupport::TimeWithZone] date_or_time
  # @return [ActiveSupport::TimeWithZone] その日の JST 0 時
  def self.beginning_of_day(date_or_time)
    if date_or_time.instance_of?(Date)
      TIME_ZONE.local(date_or_time.year, date_or_time.month, date_or_time.day)
    else
      date_or_time.in_time_zone(TIME_ZONE).beginning_of_day
    end
  end

  # @return [Date] JST での今日
  def self.today
    Time.now.in_time_zone(TIME_ZONE).to_date
  end

  def self.table_name_prefix
    'trends_'
  end

  def self.links
    @links ||= Trends::Links.new
  end

  def self.tags
    @tags ||= Trends::Tags.new
  end

  def self.statuses
    @statuses ||= Trends::Statuses.new
  end

  def self.register!(status)
    [links, tags, statuses].each { |trend_type| trend_type.register(status) }
  end

  def self.refresh!
    [links, tags, statuses].each(&:refresh)
  end

  def self.request_review!
    return if skip_review? || !enabled?

    links_requiring_review    = links.request_review
    tags_requiring_review     = tags.request_review
    statuses_requiring_review = statuses.request_review

    return if links_requiring_review.empty? && tags_requiring_review.empty? && statuses_requiring_review.empty?

    User.those_who_can(:manage_taxonomies).includes(:account).find_each do |user|
      AdminMailer.with(recipient: user.account).new_trends(links_requiring_review, tags_requiring_review, statuses_requiring_review).deliver_later! if user.allows_trends_review_emails?
    end
  end

  def self.enabled?
    Setting.trends
  end

  def self.skip_review?
    Setting.trendable_by_default
  end

  def self.available_locales
    @available_locales ||= I18n.available_locales.map { |locale| locale.to_s.split(/[_-]/).first }.uniq
  end
end
