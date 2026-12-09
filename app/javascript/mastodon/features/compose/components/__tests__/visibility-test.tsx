// lalafell.org: 投稿欄の公開範囲ボタンとメニューに、見出しと同じアイコンが付いているかを見る
import { Provider } from 'react-redux';

import { fireEvent } from '@testing-library/react';

import { changeComposeVisibility } from '@/mastodon/actions/compose_typed';
import { store } from '@/mastodon/store';
import { render, screen } from '@/testing/rendering';

import { ComposeVisibility } from '../visibility';

// jsdom に無いもの（メニューの matchMedia）を空で置く
beforeAll(() => {
  const noop = () => undefined;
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
});

describe('lalafell.org: 投稿欄の公開範囲', () => {
  it('ボタンとメニューの各項目に公開範囲のアイコンが付く', () => {
    store.dispatch(changeComposeVisibility('unlisted'));
    render(
      <Provider store={store}>
        <ComposeVisibility />
      </Provider>,
    );

    const trigger = screen.getByRole('button', { name: /Quiet public/ });
    expect(trigger.querySelector('.icon-leading')).not.toBeNull();

    fireEvent.click(trigger);

    for (const visibility of ['public', 'unlisted', 'private', 'direct']) {
      expect(
        document.querySelector(
          `[role="menuitemradio"] .icon-visibility-${visibility}`,
        ),
      ).not.toBeNull();
    }
    // 選ばれている項目（ひかえめな公開）にも同じアイコン
    expect(
      document.querySelector(
        '[role="menuitemradio"][aria-checked="true"] .icon-visibility-unlisted',
      ),
    ).not.toBeNull();
  });
});
