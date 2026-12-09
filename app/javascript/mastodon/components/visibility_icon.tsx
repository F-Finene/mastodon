import { defineMessages, useIntl } from 'react-intl';

import AlternateEmailIcon from '@/material-icons/400-24px/alternate_email.svg?react';
import LockIcon from '@/material-icons/400-24px/lock.svg?react';
// lalafell.org: ひかえめな公開は 4.2 までと同じ開いた鍵（上流は quiet_time の月）
import LockOpenIcon from '@/material-icons/400-24px/lock_open.svg?react';
import PublicIcon from '@/material-icons/400-24px/public.svg?react';
import type { StatusVisibility } from 'mastodon/models/status';

import { Icon } from './icon';
import type { IconProp } from './icon';

// lalafell.org: 投稿欄の公開範囲ボタンとメニューでも同じアイコンを使うので出しておく
export const visibilityIconComponents: Record<StatusVisibility, IconProp> = {
  public: PublicIcon,
  unlisted: LockOpenIcon,
  private: LockIcon,
  direct: AlternateEmailIcon,
};

const messages = defineMessages({
  public_short: { id: 'privacy.public.short', defaultMessage: 'Public' },
  unlisted_short: {
    id: 'privacy.unlisted.short',
    defaultMessage: 'Quiet public',
  },
  private_short: {
    id: 'privacy.private.short',
    defaultMessage: 'Followers',
  },
  direct_short: {
    id: 'privacy.direct.short',
    defaultMessage: 'Specific people',
  },
});

// lalafell.org: 見出しのアイコンのツールチップ用に、公開範囲の名前だけを返す
export const useVisibilityText = (visibility: StatusVisibility) => {
  const intl = useIntl();
  return intl.formatMessage(messages[`${visibility}_short`]);
};

export const VisibilityIcon: React.FC<{ visibility: StatusVisibility }> = ({
  visibility,
}) => {
  const intl = useIntl();

  const visibilityIconInfo = {
    public: {
      icon: 'globe',
      iconComponent: PublicIcon,
      text: intl.formatMessage(messages.public_short),
    },
    unlisted: {
      icon: 'unlock',
      iconComponent: LockOpenIcon,
      text: intl.formatMessage(messages.unlisted_short),
    },
    private: {
      icon: 'lock',
      iconComponent: LockIcon,
      text: intl.formatMessage(messages.private_short),
    },
    direct: {
      icon: 'at',
      iconComponent: AlternateEmailIcon,
      text: intl.formatMessage(messages.direct_short),
    },
  };

  const visibilityIcon = visibilityIconInfo[visibility];

  return (
    <Icon
      id={visibilityIcon.icon}
      icon={visibilityIcon.iconComponent}
      aria-label={visibilityIcon.text}
    />
  );
};
