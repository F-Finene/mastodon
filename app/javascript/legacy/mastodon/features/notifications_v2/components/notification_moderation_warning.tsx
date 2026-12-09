import { ModerationWarning } from '@/legacy/mastodon/features/notifications/components/moderation_warning';
import type { NotificationGroupModerationWarning } from '@/legacy/mastodon/models/notification_group';

export const NotificationModerationWarning: React.FC<{
  notification: NotificationGroupModerationWarning;
  unread: boolean;
}> = ({ notification: { moderationWarning }, unread }) => (
  <ModerationWarning
    action={moderationWarning.action}
    id={moderationWarning.id}
    unread={unread}
  />
);
