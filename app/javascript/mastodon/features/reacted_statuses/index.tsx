// lalafell.org: リアクションした投稿の一覧（5.0 のお気に入り一覧 favourited_statuses と同じ作り）
import { useEffect, useCallback } from 'react';

import { defineMessages, useIntl, FormattedMessage } from 'react-intl';

import { Helmet } from '@unhead/react/helmet';

import { Column } from '@/mastodon/components/column';
import { ColumnHeader } from '@/mastodon/components/column_header';
import {
  fetchReactedStatuses,
  expandReactedStatuses,
} from 'mastodon/actions/reactions';
import StatusList from 'mastodon/components/status_list';
import { getStatusList } from 'mastodon/selectors';
import { useAppDispatch, useAppSelector } from 'mastodon/store';

const messages = defineMessages({
  heading: { id: 'column.reactions', defaultMessage: 'Reacted posts' },
});

const ReactedStatuses: React.FC<{
  columnId?: string;
  multiColumn: boolean;
}> = ({ columnId, multiColumn }) => {
  const dispatch = useAppDispatch();
  const intl = useIntl();
  const statusIds = useAppSelector((state) =>
    getStatusList(state, 'reactions'),
  );
  const isLoading = useAppSelector(
    (state) =>
      state.status_lists.getIn(['reactions', 'isLoading'], true) as boolean,
  );
  const hasMore = useAppSelector(
    (state) => !!state.status_lists.getIn(['reactions', 'next']),
  );

  useEffect(() => {
    dispatch(fetchReactedStatuses());
  }, [dispatch]);

  const handleLoadMore = useCallback(() => {
    dispatch(expandReactedStatuses());
  }, [dispatch]);

  const emptyMessage = (
    <FormattedMessage
      id='empty_column.reacted_statuses'
      defaultMessage="You don't have any reaction posts yet. When you react one, it will show up here."
    />
  );

  const title = intl.formatMessage(messages.heading);

  return (
    <Column bindToDocument={!multiColumn} label={title}>
      <ColumnHeader title={title} withBackButton={multiColumn && 'auto'} />

      <StatusList
        trackScroll
        statusIds={statusIds}
        scrollKey={`reacted_statuses-${columnId}`}
        hasMore={hasMore}
        isLoading={isLoading}
        onLoadMore={handleLoadMore}
        emptyMessage={emptyMessage}
        bindToDocument={!multiColumn}
        timelineId='reactions'
      />

      <Helmet>
        <title>{title}</title>
        <meta name='robots' content='noindex' />
      </Helmet>
    </Column>
  );
};

// eslint-disable-next-line import/no-default-export
export default ReactedStatuses;
