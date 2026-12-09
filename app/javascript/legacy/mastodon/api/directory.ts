import { apiRequestGet } from '@/legacy/mastodon/api';
import type { ApiAccountJSON } from '@/legacy/mastodon/api_types/accounts';

export const apiGetDirectory = (
  params: {
    order: string;
    local: boolean;
    offset?: number;
  },
  limit = 20,
) =>
  apiRequestGet<ApiAccountJSON[]>('v1/directory', {
    ...params,
    limit,
  });
