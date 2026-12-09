import { FormattedMessage } from 'react-intl';

import { Link } from 'react-router-dom';

import SmileIcon from '@/material-icons/400-24px/sentiment_satisfied.svg?react';
import { ReactionEmoji } from '@/legacy/mastodon/components/status_reaction_bar';
import type { NotificationGroupReaction } from '@/legacy/mastodon/models/notification_group';
import { useAppSelector } from '@/legacy/mastodon/store';

import type { LabelRenderer } from './notification_group_with_status';
import { NotificationGroupWithStatus } from './notification_group_with_status';

const labelRenderer: LabelRenderer = (displayedName, total, seeMoreHref) => {
  if (total === 1)
    return (
      <FormattedMessage
        id='notification.reaction'
        defaultMessage='{name} reacted your post'
        values={{ name: displayedName }}
      />
    );

  return (
    <FormattedMessage
      id='notification.reaction.name_and_others_with_link'
      defaultMessage='{name} and <a>{count, plural, one {# other} other {# others}}</a> reacted your post'
      values={{
        name: displayedName,
        count: total - 1,
        a: (chunks) =>
          seeMoreHref ? <Link to={seeMoreHref}>{chunks}</Link> : chunks,
      }}
    />
  );
};

export const NotificationReaction: React.FC<{
  notification: NotificationGroupReaction;
  unread: boolean;
}> = ({ notification, unread }) => {
  const { statusId, emojiReaction } = notification;
  const statusAccount = useAppSelector(
    (state) =>
      state.accounts.get(state.statuses.getIn([statusId, 'account']) as string)
        ?.acct,
  );

  return (
    <NotificationGroupWithStatus
      type='reaction'
      icon={SmileIcon}
      iconId='smile-o'
      iconElement={
        emojiReaction ? (
          <span className='notification-group__reaction-emoji'>
            <ReactionEmoji
              hovered={false}
              emoji={emojiReaction.name}
              domain={emojiReaction.domain}
              url={emojiReaction.url}
              static_url={emojiReaction.static_url}
            />
          </span>
        ) : undefined
      }
      accountIds={notification.sampleAccountIds}
      statusId={notification.statusId}
      timestamp={notification.latest_page_notification_at}
      count={notification.notifications_count}
      labelRenderer={labelRenderer}
      labelSeeMoreHref={
        statusAccount ? `/@${statusAccount}/${statusId}/reactions` : undefined
      }
      unread={unread}
    />
  );
};
