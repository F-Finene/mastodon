import { useCallback } from 'react';

import { FormattedMessage } from 'react-intl';

import { changeComposeVisibility } from '@/mastodon/actions/compose_typed';
import type { StatusVisibility } from '@/mastodon/api_types/statuses';
import { Button, CaretIcon } from '@/mastodon/components/button';
import { Icon } from '@/mastodon/components/icon';
import {
  Menu,
  MenuList,
  MenuTrigger,
  MenuItemGroup,
  MenuItemRadio,
} from '@/mastodon/components/menu';
import { Tooltip } from '@/mastodon/components/tooltip';
import { visibilityIconComponents } from '@/mastodon/components/visibility_icon';
import { useAppDispatch, useAppSelector } from '@/mastodon/store';

import { selectComposePrivacy } from './selectors';

export const ComposeVisibility: React.FC<{ className?: string }> = ({
  className,
}) => {
  const privacy = useAppSelector(selectComposePrivacy);
  const isEditing = useAppSelector((state) => !!state.compose.get('id'));

  // lalafell.org: 非公開の返信でも公開範囲のメニューを出す（4.7.7 と同じく 4 択から選び直せるように）。
  // 5.0 の「メンションした人に見えます」という説明は、メニューの非公開の返信の説明に移した

  if (isEditing) {
    return (
      <div className={className}>
        <Tooltip
          renderTextWhenClosed
          text={
            <FormattedMessage
              id='compose.privacy.editing'
              defaultMessage='Visibility can’t be edited after a post has been published.'
            />
          }
        >
          {({ getTooltipProps, tooltipId }) => (
            <Button
              {...getTooltipProps()}
              size='sm'
              leadingIcon={visibilityIconComponents[privacy]}
              aria-disabled
              aria-describedby={tooltipId}
            >
              <ComposeVisibilityButtonText privacy={privacy} />
            </Button>
          )}
        </Tooltip>
      </div>
    );
  }

  return (
    <div className={className}>
      <Menu>
        <MenuTrigger
          as={Button}
          size='sm'
          leadingIcon={visibilityIconComponents[privacy]}
          trailingIcon={CaretIcon}
        >
          <ComposeVisibilityButtonText privacy={privacy} />
        </MenuTrigger>

        <ComposeVisibilityMenu />
      </Menu>
    </div>
  );
};

// lalafell.org: ボタンの表示は 4.7.7 と同じ短い名前（公開 / ひかえめな公開 / フォロワー / 非公開の返信）
export const ComposeVisibilityButtonText: React.FC<{
  privacy: StatusVisibility;
}> = ({ privacy }) => {
  switch (privacy) {
    case 'public':
      return (
        <FormattedMessage id='privacy.public.short' defaultMessage='Public' />
      );
    case 'unlisted':
      return (
        <FormattedMessage
          id='privacy.unlisted.short'
          defaultMessage='Quiet public'
        />
      );
    case 'private':
      return (
        <FormattedMessage
          id='privacy.private.short'
          defaultMessage='Followers'
        />
      );
    case 'direct':
      return (
        <FormattedMessage
          id='privacy.direct.short'
          defaultMessage='Private mention'
        />
      );
  }

  return '-';
};

// lalafell.org: 5.0 の「公開 / フォロワー ＋ 検索結果に出さない（チェック）」は、アカウント全体の
// 「公開投稿を検索できるようにする」と紛らわしいので、4.7.7 と同じ 4 択に戻す
const ComposeVisibilityMenu: React.FC = () => {
  const privacy = useAppSelector(selectComposePrivacy);

  const dispatch = useAppDispatch();
  const handlePrivacyChange = useCallback(
    ({ value }: { value: string }) => {
      if (value !== privacy) {
        dispatch(changeComposeVisibility(value as StatusVisibility));
      }
    },
    [dispatch, privacy],
  );

  return (
    <MenuList placement='bottom-start' offset={4} maxWidth={320}>
      <MenuItemGroup
        label={
          <FormattedMessage
            id='compose.visibility.title'
            defaultMessage='Visibility'
          />
        }
      >
        <MenuItemRadio
          name='visibility'
          value='public'
          checked={privacy === 'public'}
          onChange={handlePrivacyChange}
          description={
            <FormattedMessage
              id='privacy.public.long'
              defaultMessage='Anyone on and off Mastodon'
            />
          }
        >
          <VisibilityItemLabel visibility='public'>
            <FormattedMessage
              id='privacy.public.short'
              defaultMessage='Public'
            />
          </VisibilityItemLabel>
        </MenuItemRadio>

        <MenuItemRadio
          name='visibility'
          value='unlisted'
          checked={privacy === 'unlisted'}
          onChange={handlePrivacyChange}
          description={
            <FormattedMessage
              id='privacy.unlisted.long'
              defaultMessage='Hidden from Mastodon search results, trending, and public timelines'
            />
          }
        >
          <VisibilityItemLabel visibility='unlisted'>
            <FormattedMessage
              id='privacy.unlisted.short'
              defaultMessage='Quiet public'
            />
          </VisibilityItemLabel>
        </MenuItemRadio>

        <MenuItemRadio
          name='visibility'
          value='private'
          checked={privacy === 'private'}
          onChange={handlePrivacyChange}
          description={
            <FormattedMessage
              id='privacy.private.long'
              defaultMessage='Only your followers'
            />
          }
        >
          <VisibilityItemLabel visibility='private'>
            <FormattedMessage
              id='privacy.private.short'
              defaultMessage='Followers'
            />
          </VisibilityItemLabel>
        </MenuItemRadio>

        <MenuItemRadio
          name='visibility'
          value='direct'
          checked={privacy === 'direct'}
          onChange={handlePrivacyChange}
          description={
            <FormattedMessage
              id='privacy.direct.long'
              defaultMessage='Everyone mentioned in the post'
            />
          }
        >
          <VisibilityItemLabel visibility='direct'>
            <FormattedMessage
              id='privacy.direct.short'
              defaultMessage='Private mention'
            />
          </VisibilityItemLabel>
        </MenuItemRadio>
      </MenuItemGroup>
    </MenuList>
  );
};

// lalafell.org: メニューの各項目にも、見出しと同じ公開範囲のアイコンを付ける
// （MenuItemRadio のアイコン枠はチェックマーク用なので、名前の前に並べる）
const VisibilityItemLabel: React.FC<{
  visibility: StatusVisibility;
  children: React.ReactNode;
}> = ({ visibility, children }) => (
  <span className='compose-visibility__item-label'>
    <Icon
      id={`visibility-${visibility}`}
      icon={visibilityIconComponents[visibility]}
    />
    {children}
  </span>
);
