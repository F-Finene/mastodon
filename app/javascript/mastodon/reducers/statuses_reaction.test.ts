// lalafell.org: ストリーミングの emoji_reaction を投稿のリアクション一覧に反映する
import { fromJS } from 'immutable';

import { describe, expect, it } from 'vitest';

import { STATUS_REACTION_UPDATE } from '../actions/interactions';

import statuses from './statuses';

type State = NonNullable<Parameters<typeof statuses>[0]>;

interface PlainReaction {
  name: string;
  count: number;
  me: boolean;
  domain?: string | null;
  status_id?: string;
}

interface PlainStatus {
  reactions: PlainReaction[];
  reactions_count: number;
}

const initial = () =>
  fromJS({
    '1': {
      id: '1',
      reactions_count: 3,
      reactions: [
        { name: '👍', count: 2, me: false, users: [] },
        {
          name: 'blob',
          count: 1,
          me: true,
          domain: null,
          url: 'https://example.com/blob.png',
          users: [],
        },
      ],
    },
  }) as unknown as State;

const update = (
  state: State,
  reaction: Record<string, unknown>,
  me = '10',
) => statuses(state, { type: STATUS_REACTION_UPDATE, reaction, me });

const statusOf = (state: State) =>
  (state.toJS() as unknown as Record<string, PlainStatus>)['1'];

describe('STATUS_REACTION_UPDATE', () => {
  it('replaces the matching reaction and recomputes the total', () => {
    const status = statusOf(
      update(initial(), {
        status_id: '1',
        name: '👍',
        count: 3,
        account_ids: ['8', '9', '10'],
        users: [],
      }),
    );

    expect(status?.reactions[0]).toMatchObject({ count: 3, me: true });
    expect(status?.reactions[0]).not.toHaveProperty('status_id');
    expect(status?.reactions_count).toBe(4);
  });

  it('matches custom emoji by name and domain', () => {
    const status = statusOf(
      update(initial(), {
        status_id: '1',
        name: 'blob',
        domain: 'remote.example',
        count: 1,
        account_ids: ['8'],
        users: [],
      }),
    );

    expect(status?.reactions).toHaveLength(3);
    expect(status?.reactions[1]).toMatchObject({ name: 'blob', me: true });
  });

  it('removes a reaction whose count dropped to zero', () => {
    const status = statusOf(
      update(initial(), {
        status_id: '1',
        name: 'blob',
        domain: null,
        count: 0,
        account_ids: [],
        users: [],
      }),
    );

    expect(status?.reactions.map((r) => r.name)).toEqual(['👍']);
    expect(status?.reactions_count).toBe(2);
  });

  it('ignores statuses that are not loaded', () => {
    const state = initial();

    expect(
      update(state, {
        status_id: '2',
        name: '👍',
        count: 1,
        account_ids: ['8'],
        users: [],
      }),
    ).toBe(state);
  });
});
