import { fromJS } from 'immutable';

import { render, screen } from '@/testing/rendering';

import MediaGallery from '../media_gallery';

// lalafell.org: 5 枚以上は横 1 列のカルーセル、4 枚以下は上流の格子のまま
const buildMedia = (count, aspect = 0.5) => fromJS(
  Array.from({ length: count }, (_, i) => ({
    id: `${i + 1}`,
    type: 'image',
    url: `https://example.com/${i + 1}.png`,
    preview_url: `https://example.com/${i + 1}_small.png`,
    description: `image ${i + 1}`,
    blurhash: null,
    meta: { small: { width: 100, height: Math.round(100 / aspect), aspect } },
  })),
);

const renderGallery = (media) => render(
  <MediaGallery media={media} height={110} visible onOpenMedia={vi.fn()} defaultWidth={600} />,
);

describe('<MediaGallery />', () => {
  it('keeps the grid for 4 attachments', () => {
    const { container } = renderGallery(buildMedia(4));

    expect(container.querySelector('.media-gallery--carousel')).toBeNull();
    expect(container.querySelector('.media-gallery__carousel')).toBeNull();
    expect(container.querySelectorAll('.media-gallery__item')).toHaveLength(4);
  });

  it('renders a carousel with a counter for 6 attachments', () => {
    // jsdom はレイアウトしないので、横にはみ出している状態を作る
    vi.spyOn(HTMLElement.prototype, 'scrollWidth', 'get').mockReturnValue(1200);
    vi.spyOn(HTMLElement.prototype, 'clientWidth', 'get').mockReturnValue(400);

    const { container } = renderGallery(buildMedia(6));

    expect(container.querySelector('.media-gallery--carousel')).not.toBeNull();

    const scroller = container.querySelector('.media-gallery__carousel');
    expect(scroller).not.toBeNull();
    expect(scroller.querySelectorAll('.media-gallery__item')).toHaveLength(6);
    expect(screen.getByText('1 / 6')).toBeDefined();
    expect(screen.getByRole('button', { name: 'Next media' })).toBeDefined();
    expect(screen.queryByRole('button', { name: 'Previous media' })).toBeNull();

    vi.restoreAllMocks();
  });

  it('sizes carousel items by their own aspect ratio', () => {
    const { container } = renderGallery(buildMedia(5, 0.75));

    const item = container.querySelector('.media-gallery__carousel .media-gallery__item');
    expect(item.style.aspectRatio).toMatch(/^0\.75\b/);
  });
});
