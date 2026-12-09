import { apiGetFeaturedTags } from '@/legacy/mastodon/api/accounts';
import { createDataLoadingThunk } from '@/legacy/mastodon/store/typed_functions';

export const fetchFeaturedTags = createDataLoadingThunk(
  'accounts/featured_tags',
  ({ accountId }: { accountId: string }) => apiGetFeaturedTags(accountId),
);
