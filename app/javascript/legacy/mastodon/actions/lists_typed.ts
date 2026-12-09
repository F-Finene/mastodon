import { apiCreate, apiUpdate, apiGetLists } from '@/legacy/mastodon/api/lists';
import type { List } from '@/legacy/mastodon/models/list';
import { createDataLoadingThunk } from '@/legacy/mastodon/store/typed_functions';

export const createList = createDataLoadingThunk(
  'list/create',
  (list: Partial<List>) => apiCreate(list),
);

export const updateList = createDataLoadingThunk(
  'list/update',
  (list: Partial<List>) => apiUpdate(list),
);

export const fetchLists = createDataLoadingThunk('lists/fetch', () =>
  apiGetLists(),
);
