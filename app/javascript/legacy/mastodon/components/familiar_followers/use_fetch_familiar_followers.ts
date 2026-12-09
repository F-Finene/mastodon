import { useEffect } from 'react';

import { fetchAccountsFamiliarFollowers } from '@/legacy/mastodon/actions/accounts_familiar_followers';
import { useIdentity } from '@/legacy/mastodon/identity_context';
import { getAccountFamiliarFollowers } from '@/legacy/mastodon/selectors/accounts';
import { useAppDispatch, useAppSelector } from '@/legacy/mastodon/store';
import { me } from '@/legacy/mastodon/initial_state';

export const useFetchFamiliarFollowers = ({
  accountId,
}: {
  accountId?: string;
}) => {
  const dispatch = useAppDispatch();
  const familiarFollowers = useAppSelector((state) =>
    accountId ? getAccountFamiliarFollowers(state, accountId) : null,
  );
  const { signedIn } = useIdentity();

  const hasNoData = familiarFollowers === null;

  useEffect(() => {
    if (hasNoData && signedIn && accountId && accountId !== me) {
      void dispatch(fetchAccountsFamiliarFollowers({ id: accountId }));
    }
  }, [dispatch, accountId, hasNoData, signedIn]);

  return {
    familiarFollowers: hasNoData ? [] : familiarFollowers,
    isLoading: hasNoData,
  };
};
