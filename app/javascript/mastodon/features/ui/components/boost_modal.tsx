import { useCallback, useState } from 'react';

import { FormattedMessage } from 'react-intl';

import { Button, CaretIcon } from '@/mastodon/components/button';
import { Icon } from '@/mastodon/components/icon';
import {
  Menu,
  MenuItemRadio,
  MenuList,
  MenuTrigger,
} from '@/mastodon/components/menu';
import {
  ModalActions,
  ModalBody,
  ModalShell,
  ModalTitle,
} from '@/mastodon/components/modal_shell/redesign';
import { StatusBoostIcon } from '@/mastodon/components/status/icons';
import { QuotedStatus } from '@/mastodon/components/status/quote';
import { ComposeVisibilityButtonText } from '@/mastodon/features/compose/components/visibility';
import { useStatus } from '@/mastodon/hooks/useStatus';
import type { StatusVisibility } from '@/mastodon/models/status';
import { useAppSelector } from '@/mastodon/store';

import classes from './boost_modal.module.scss';

export const BoostModal: React.FC<{
  statusId: string;
  onClose: () => void;
  onReblog: (privacy: StatusVisibility) => void;
}> = ({ statusId, onReblog, onClose }) => {
  const defaultPrivacy = useAppSelector(
    (state) => state.compose.get('default_privacy') as StatusVisibility,
  );

  const status = useStatus(statusId);
  const statusVisibility = status?.visibility;

  const [privacy, setPrivacy] = useState<StatusVisibility>(
    statusVisibility === 'private' ? 'private' : defaultPrivacy,
  );

  // lalafell.org: 投稿欄と同じく 4.7.7 の選び方（公開 / ひかえめな公開 / フォロワー）に戻す
  const handlePrivacyChange = useCallback(({ value }: { value: string }) => {
    setPrivacy(value as StatusVisibility);
  }, []);

  const handleReblog = useCallback(() => {
    onReblog(privacy);
    onClose();
  }, [onReblog, onClose, privacy]);

  return (
    <ModalShell maxWidth={600}>
      <ModalTitle className={classes.header}>
        <Icon icon={StatusBoostIcon} className={classes.headerIcon} />
        {status?.reblogged ? (
          <FormattedMessage
            id='boost_modal.undo_reblog'
            defaultMessage='Unboost post?'
            tagName='span'
          />
        ) : (
          <FormattedMessage
            id='boost_modal.reblog'
            defaultMessage='Boost post?'
            tagName='span'
          />
        )}

        <span className={classes.subheader}>
          <FormattedMessage
            id='boost_modal.combo'
            defaultMessage='You can press {combo} to skip this next time'
            values={{
              combo: (
                <span className='hotkey-combination'>
                  <kbd>Shift</kbd>+
                  <Icon icon={StatusBoostIcon} />
                </span>
              ),
            }}
          />
        </span>
      </ModalTitle>

      <ModalBody>
        <QuotedStatus id={statusId} disableOpen />
      </ModalBody>

      <ModalActions>
        <Menu>
          <MenuTrigger size='sm' trailingIcon={CaretIcon}>
            <ComposeVisibilityButtonText privacy={privacy} />
          </MenuTrigger>

          <MenuList placement='bottom-start' maxWidth={320}>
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
              <FormattedMessage
                id='privacy.public.short'
                defaultMessage='Public'
              />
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
              <FormattedMessage
                id='privacy.unlisted.short'
                defaultMessage='Quiet public'
              />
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
              <FormattedMessage
                id='privacy.private.short'
                defaultMessage='Followers'
              />
            </MenuItemRadio>
          </MenuList>
        </Menu>

        <div>
          <Button size='sm' variant='ghost' onClick={onClose}>
            <FormattedMessage
              id='confirmation_modal.cancel'
              defaultMessage='Cancel'
            />
          </Button>

          <Button size='sm' variant='solid' onClick={handleReblog}>
            {status?.reblogged ? (
              <FormattedMessage
                id='status.cancel_reblog_private'
                defaultMessage='Unboost'
              />
            ) : (
              <FormattedMessage id='status.reblog' defaultMessage='Boost' />
            )}
          </Button>
        </div>
      </ModalActions>
    </ModalShell>
  );
};
