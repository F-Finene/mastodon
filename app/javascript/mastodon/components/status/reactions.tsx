// lalafell.org: 絵文字リアクション。5.0 で投稿の表示が components/status/ に作り直されたので、
// 4.7.7 から持ってきたリアクションの部品（.jsx、Immutable の status を受け取る）をここでつなぐ。
import { useCallback, useMemo } from 'react';

import { useIntl } from 'react-intl';

import type { Map as ImmutableMap } from 'immutable';

import { SmileyIcon } from '@phosphor-icons/react';

import { reaction } from '@/mastodon/actions/interactions';
import ImportedReactionDropdownMenuContainer from '@/mastodon/containers/reaction_dropdown_menu_container';
import ImportedStatusReactionBar from '@/mastodon/containers/status_reaction_bar_container';
import { useCurrentAccountId } from '@/mastodon/hooks/useAccountId';
import { makeGetStatus } from '@/mastodon/selectors';
import { useAppDispatch, useAppSelector } from '@/mastodon/store';
import type { RootState } from '@/mastodon/store';

import { ToggleIconButton } from '../button';

type LegacyStatus = ImmutableMap<string, unknown>;

const StatusReactionBar = ImportedStatusReactionBar as unknown as React.FC<{
  status: LegacyStatus;
  noMargin?: boolean;
}>;

const ReactionDropdownMenuContainer =
  ImportedReactionDropdownMenuContainer as unknown as React.FC<{
    status: LegacyStatus;
    onReaction: (status: LegacyStatus, name: string) => void;
    disabled?: boolean;
    title?: string;
    children: React.ReactElement;
  }>;

// リアクションの部品は、アカウントとリアクションした人が展開済みの Immutable の status を前提にしている。
// contextType を 'detailed' にして、フィルタで隠れる投稿でも null にならないようにする（隠すかどうかは Status 側が決める）
function useLegacyStatus(statusId: string): LegacyStatus | null {
  const getStatus = useMemo(
    () =>
      makeGetStatus() as unknown as (
        state: RootState,
        props: { id: string; contextType: string },
      ) => LegacyStatus | null,
    [],
  );

  return useAppSelector((state) =>
    getStatus(state, { id: statusId, contextType: 'detailed' }),
  );
}

// 5.0 の投稿表示も通知も flex の gap で間を取るので、バー自身の上の余白（4.7.7 の 15px）は常に外す
export const StatusReactions: React.FC<{ statusId: string }> = ({
  statusId,
}) => {
  const status = useLegacyStatus(statusId);

  if (!status) {
    return null;
  }

  return <StatusReactionBar status={status} noMargin />;
};

export const StatusReactionButton: React.FC<{ statusId: string }> = ({
  statusId,
}) => {
  const intl = useIntl();
  const dispatch = useAppDispatch();
  const status = useLegacyStatus(statusId);
  const signedIn = !!useCurrentAccountId();

  const handleReaction = useCallback(
    (target: LegacyStatus, name: string) => {
      dispatch(reaction(target, name));
    },
    [dispatch],
  );

  if (!status) {
    return null;
  }

  const title = intl.formatMessage({
    id: 'status.reaction',
    defaultMessage: 'Reaction',
  });

  return (
    <ReactionDropdownMenuContainer
      status={status}
      onReaction={handleReaction}
      disabled={!signedIn}
      title={title}
    >
      <ToggleIconButton
        size='sm'
        variant='ghost'
        icon={SmileyIcon}
        active={!!status.get('reacted')}
        disabled={!signedIn}
      >
        {title}
      </ToggleIconButton>
    </ReactionDropdownMenuContainer>
  );
};
