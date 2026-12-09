import { apiRequestGet } from '@/legacy/mastodon/api';
import type { ApiAsyncRefreshJSON } from '@/legacy/mastodon/api_types/async_refreshes';

export const apiGetAsyncRefresh = (id: string) =>
  apiRequestGet<ApiAsyncRefreshJSON>(`v1_alpha/async_refreshes/${id}`);
