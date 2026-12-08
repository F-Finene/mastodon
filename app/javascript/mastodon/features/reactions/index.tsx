// lalafell.org: 投稿にリアクションした人の一覧（5.0 の favourites と同じ作り）
import { useCallback, useEffect } from 'react';

import { defineMessages, FormattedMessage, useIntl } from 'react-intl';

import { useParams } from 'react-router-dom';

import type { List as ImmutableList } from 'immutable';

import { ArrowClockwiseIcon } from '@phosphor-icons/react';
import { Helmet } from '@unhead/react/helmet';

import {
  ColumnHeader,
  ColumnHeaderButton,
} from '@/mastodon/components/column_header';
import { useAppDispatch, useAppSelector } from '@/mastodon/store';
import { fetchReactions } from 'mastodon/actions/interactions';
import { Account } from 'mastodon/components/account';
import { Column } from 'mastodon/components/column';
import { LoadingIndicator } from 'mastodon/components/loading_indicator';
import ScrollableList from 'mastodon/components/scrollable_list';

const messages = defineMessages({
  title: { id: 'status.reactions_title', defaultMessage: 'Post Reactions' },
  refresh: { id: 'refresh', defaultMessage: 'Refresh' },
});

const Reactions: React.FC<{ multiColumn?: boolean }> = ({ multiColumn }) => {
  const dispatch = useAppDispatch();
  const intl = useIntl();

  const { statusId } = useParams<{ statusId?: string }>();

  // reacted_by はアカウント ID の List をそのまま持つ（ページ送りなし）
  const accountIds = useAppSelector(
    (state) =>
      state.user_lists.getIn(['reacted_by', statusId]) as
        | ImmutableList<string>
        | undefined,
  );

  useEffect(() => {
    if (!accountIds) {
      dispatch(fetchReactions(statusId));
    }
  }, [accountIds, dispatch, statusId]);

  const handleRefresh = useCallback(() => {
    dispatch(fetchReactions(statusId));
  }, [dispatch, statusId]);

  if (!accountIds) {
    return (
      <Column>
        <LoadingIndicator />
      </Column>
    );
  }

  const emptyMessage = (
    <FormattedMessage
      id='empty_column.reactions'
      defaultMessage='No one has reacted this post yet. When someone does, they will show up here.'
    />
  );

  return (
    <Column bindToDocument={!multiColumn}>
      <ColumnHeader
        withBackButton
        title={intl.formatMessage(messages.title)}
        extraButtons={
          <ColumnHeaderButton icon={ArrowClockwiseIcon} onClick={handleRefresh}>
            {intl.formatMessage(messages.refresh)}
          </ColumnHeaderButton>
        }
      />

      <ScrollableList
        scrollKey='reactions'
        emptyMessage={emptyMessage}
        bindToDocument={!multiColumn}
      >
        {accountIds.map((id) => (
          <Account key={id} id={id} reference='status' />
        ))}
      </ScrollableList>

      <Helmet>
        <meta name='robots' content='noindex' />
      </Helmet>
    </Column>
  );
};

// eslint-disable-next-line import/no-default-export
export default Reactions;
