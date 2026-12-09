// lalafell.org: 5.0 の新しい投稿表示に、絵文字リアクションのバーとボタンがつながっているかを見る
import { fromJS } from 'immutable';
import { Provider } from 'react-redux';

import { fireEvent } from '@testing-library/react';

import { importFetchedStatus } from '@/mastodon/actions/importer';
import { STORE_HYDRATE } from '@/mastodon/actions/store';
import { makeGetStatus } from '@/mastodon/selectors';
import { store } from '@/mastodon/store';
import { accountFactoryAPI, statusFactoryAPI } from '@/testing/factories';
import { render, screen } from '@/testing/rendering';

import { Status } from '..';

// jsdom に無いものを空で置く（ハッシュタグバーの ResizeObserver、メニューの matchMedia）
beforeAll(() => {
  const noop = () => undefined;
  vi.stubGlobal(
    'ResizeObserver',
    class {
      observe = noop;
      unobserve = noop;
      disconnect = noop;
    },
  );
  vi.stubGlobal(
    'matchMedia',
    vi.fn((query: string) => ({
      matches: false,
      media: query,
      onchange: null,
      addEventListener: noop,
      removeEventListener: noop,
      dispatchEvent: () => false,
    })),
  );

  // 絵文字の表示は meta.locale を見る
  store.dispatch({
    type: STORE_HYDRATE,
    state: fromJS({ meta: { locale: 'en' }, role: { permissions: '0' } }),
  });
});

const author = accountFactoryAPI({ id: '10', username: 'author' });
const reactor = accountFactoryAPI({ id: '11', username: 'reactor' });

function importStatus(id: string, overrides = {}) {
  store.dispatch(
    importFetchedStatus(
      statusFactoryAPI({
        id,
        account: author,
        content: '<p>reaction test</p>',
        reactions_count: 2,
        reacted: true,
        reactions: [
          { name: '👍', count: 1, me: true, users: [reactor] },
          {
            name: 'blobcat',
            count: 1,
            me: false,
            url: 'https://example.com/blobcat.png',
            static_url: 'https://example.com/blobcat_static.png',
            users: [reactor],
          },
        ],
        ...overrides,
      }),
    ),
  );
}

function renderStatus(id: string, contextType?: 'detailed') {
  return render(
    <Provider store={store}>
      <Status id={id} contextType={contextType} />
    </Provider>,
  );
}

describe('lalafell.org: 絵文字リアクション', () => {
  it('タイムラインの投稿に、リアクションのバーとボタンが出る', () => {
    importStatus('100');
    const { container } = renderStatus('100');

    const bar = container.querySelector('.status-reaction-bar');
    expect(bar).not.toBeNull();
    expect(bar?.classList.contains('status-reaction-bar--empty')).toBe(false);
    expect(
      container.querySelectorAll('.status-reaction-bar__item'),
    ).toHaveLength(2);
    expect(container.querySelector('img[alt=":blobcat:"]')).not.toBeNull();

    const button = screen.getByRole('button', { name: 'Reaction' });
    expect(button.getAttribute('aria-pressed')).toBe('true');
  });

  it('詳細画面（page）にもリアクションのボタンが出る', () => {
    importStatus('101');
    renderStatus('101', 'detailed');

    expect(screen.getByRole('button', { name: 'Reaction' })).toBeTruthy();

    // 詳細の数の行にリアクションの数と、リアクションした人の一覧へのリンク
    const link = screen.getByRole('link', { name: '2 reactions' });
    expect(link.getAttribute('href')).toMatch(/\/101\/reactions$/);
  });

  it('同じ state なら同じ投稿を返す（メモ化が効いて、無関係な dispatch で描き直さない）', () => {
    importStatus('103');
    const getStatus = makeGetStatus() as unknown as (
      state: unknown,
      props: { id: string; contextType: string },
    ) => unknown;
    const props = { id: '103', contextType: 'detailed' };

    const first = getStatus(store.getState(), props);
    expect(first).not.toBeNull();
    expect(getStatus(store.getState(), props)).toBe(first);
  });

  it('詳細画面で、ひかえめな公開は「公開」でなく Quiet public と出す', () => {
    importStatus('104', { visibility: 'unlisted' });
    renderStatus('104', 'detailed');

    expect(screen.getByText('Quiet public')).toBeTruthy();
    expect(screen.queryByText('Public')).toBeNull();
  });

  it('タイムラインの見出しに、4.7 と同じく公開範囲のアイコンが出る', () => {
    importStatus('105', { visibility: 'unlisted' });
    const { container } = renderStatus('105');

    const icon = container.querySelector('.status__visibility-icon .icon');
    expect(icon?.classList.contains('icon-unlock')).toBe(true);
    expect(icon?.getAttribute('aria-label')).toBe('Quiet public');
  });

  it('見出しの公開範囲アイコンにマウスを載せると、名前のツールチップが出る', async () => {
    importStatus('106', { visibility: 'unlisted' });
    const { container } = renderStatus('106');

    const indicator = container.querySelector('.status__visibility-icon');
    expect(indicator).not.toBeNull();
    if (!indicator) return;

    expect(screen.queryByText('Quiet public')).toBeNull();
    fireEvent.mouseEnter(indicator);
    expect(await screen.findByText('Quiet public')).toBeTruthy();
  });

  it('リアクションが無い投稿では、バーを空として隠す', () => {
    importStatus('102', { reactions: [], reactions_count: 0, reacted: false });
    const { container } = renderStatus('102');

    expect(
      container.querySelector('.status-reaction-bar--empty'),
    ).not.toBeNull();
    expect(
      screen
        .getByRole('button', { name: 'Reaction' })
        .getAttribute('aria-pressed'),
    ).toBe('false');
  });
});
