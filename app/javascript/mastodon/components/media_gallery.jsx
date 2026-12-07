import PropTypes from 'prop-types';
import { PureComponent, useCallback, useEffect, useRef, useState } from 'react';

import { FormattedMessage, defineMessages, useIntl } from 'react-intl';

import classNames from 'classnames';

import { is } from 'immutable';
import ImmutablePropTypes from 'react-immutable-proptypes';

import { debounce } from 'lodash';

import ChevronLeftIcon from '@/material-icons/400-24px/chevron_left.svg?react';
import ChevronRightIcon from '@/material-icons/400-24px/chevron_right.svg?react';
import { AltTextBadge } from 'mastodon/components/alt_text_badge';
import { Blurhash } from 'mastodon/components/blurhash';
import { Icon } from 'mastodon/components/icon';
import { SpoilerButton } from 'mastodon/components/spoiler_button';
import { formatTime } from 'mastodon/features/video';

import { autoPlayGif, displayMedia, reduceMotion, useBlurhash } from '../initial_state';
import { IconButton } from './button';
import { EyeSlashIcon } from '@phosphor-icons/react';

// lalafell.org: 5 枚以上は格子ではなく、高さをそろえた横 1 列（X と同じ）。4 枚以下は上流のまま
const MAX_GRID_SIZE = 4;
const isCarouselSize = (size) => size > MAX_GRID_SIZE;

class Item extends PureComponent {

  static propTypes = {
    attachment: ImmutablePropTypes.map.isRequired,
    lang: PropTypes.string,
    standalone: PropTypes.bool,
    index: PropTypes.number.isRequired,
    size: PropTypes.number.isRequired,
    onClick: PropTypes.func.isRequired,
    displayWidth: PropTypes.number,
    visible: PropTypes.bool.isRequired,
    autoplay: PropTypes.bool,
  };

  static defaultProps = {
    standalone: false,
    index: 0,
    size: 1,
  };

  state = {
    loaded: false,
    error: false,
  };

  handleMouseEnter = (e) => {
    if (this.hoverToPlay()) {
      e.target.play();
    }
  };

  handleMouseLeave = (e) => {
    if (this.hoverToPlay()) {
      e.target.pause();
      e.target.currentTime = 0;
    }
  };

  getAutoPlay() {
    return this.props.autoplay || autoPlayGif;
  }

  hoverToPlay () {
    const { attachment } = this.props;
    return !this.getAutoPlay() && ['gifv', 'video'].includes(attachment.get('type'));
  }

  handleClick = (e) => {
    const { index, onClick } = this.props;

    if (e.button === 0 && !(e.ctrlKey || e.metaKey)) {
      if (this.hoverToPlay()) {
        e.target.pause();
        e.target.currentTime = 0;
      }
      e.preventDefault();
      onClick(index);
    }

    e.stopPropagation();
  };

  handleImageLoad = () => {
    this.setState({ loaded: true });
  };

  handleImageError = () => {
    this.setState({ error: true });
  };

  render () {
    const { attachment, lang, index, size, standalone, displayWidth, visible } = this.props;

    let badges = [], thumbnail;

    let width  = 50;
    let height = 100;

    if (size === 1) {
      width = 100;
    }

    if (size === 4 || (size === 3 && index > 0)) {
      height = 50;
    }

    // lalafell.org: 横 1 列のときは画像の縦横比で幅を決める（縦長は切らずに全体を見せる）。
    // 格子用の tall / wide は付けない。srcset の sizes は列の幅いっぱいを上限に見積もる
    const carousel = isCarouselSize(size);
    const itemStyle = carousel ? { aspectRatio: `${attachment.getIn(['meta', 'small', 'aspect']) || 1}` } : undefined;

    if (carousel) {
      width = 100;
      height = 50;
    }

    const description = attachment.getIn(['translation', 'description']) || attachment.get('description');

    if (attachment.get('type') === 'unknown') {
      return (
        <div className={classNames('media-gallery__item', { standalone, 'media-gallery__item--tall': !carousel && height === 100, 'media-gallery__item--wide': !carousel && width === 100 })} style={itemStyle} key={attachment.get('id')}>
          <a className='media-gallery__item-thumbnail' href={attachment.get('remote_url') || attachment.get('url')} style={{ cursor: 'pointer' }} title={description} lang={lang} target='_blank' rel='noopener'>
            <Blurhash
              hash={attachment.get('blurhash')}
              className='media-gallery__preview'
              dummy={!useBlurhash}
            />
          </a>
        </div>
      );
    } else if (attachment.get('type') === 'image') {
      const previewUrl   = attachment.get('preview_url');
      const previewWidth = attachment.getIn(['meta', 'small', 'width']);

      const originalUrl   = attachment.get('url');
      const originalWidth = attachment.getIn(['meta', 'original', 'width']);

      const hasSize = typeof originalWidth === 'number' && typeof previewWidth === 'number';

      const srcSet = hasSize ? `${originalUrl} ${originalWidth}w, ${previewUrl} ${previewWidth}w` : null;
      const sizes  = hasSize && (displayWidth > 0) ? `${displayWidth * (width / 100)}px` : null;

      const focusX = attachment.getIn(['meta', 'focus', 'x']) || 0;
      const focusY = attachment.getIn(['meta', 'focus', 'y']) || 0;
      const x      = ((focusX /  2) + .5) * 100;
      const y      = ((focusY / -2) + .5) * 100;

      thumbnail = (
        <a
          className='media-gallery__item-thumbnail'
          href={attachment.get('remote_url') || originalUrl}
          onClick={this.handleClick}
          target='_blank'
          rel='noopener'
        >
          <img
            src={previewUrl}
            srcSet={srcSet}
            sizes={sizes}
            alt={description}
            lang={lang}
            style={{ objectPosition: `${x}% ${y}%` }}
            onLoad={this.handleImageLoad}
            onError={this.handleImageError}
          />
        </a>
      );
    } else if (['gifv', 'video'].includes(attachment.get('type'))) {
      const autoPlay = this.getAutoPlay();
      const duration = attachment.getIn(['meta', 'original', 'duration']);

      if (attachment.get('type') === 'gifv') {
        badges.push(<span key='gif' className='media-gallery__label'>GIF</span>);
      } else {
        badges.push(<span key='video' className='media-gallery__label'>{formatTime(Math.floor(duration))}</span>);
      }

      thumbnail = (
        <div className={classNames('media-gallery__gifv', { autoplay: autoPlay })}>
          <video
            className='media-gallery__item-gifv-thumbnail'
            aria-label={description}
            lang={lang}
            role='application'
            src={attachment.get('url')}
            onClick={this.handleClick}
            onMouseEnter={this.handleMouseEnter}
            onMouseLeave={this.handleMouseLeave}
            onLoadedData={this.handleImageLoad}
            autoPlay={autoPlay}
            playsInline
            loop
            muted
          />
        </div>
      );
    }

    return (
      <div className={classNames('media-gallery__item', { standalone, 'media-gallery__item--error': this.state.error, 'media-gallery__item--tall': !carousel && height === 100, 'media-gallery__item--wide': !carousel && width === 100 })} style={itemStyle} key={attachment.get('id')}>
        <Blurhash
          hash={attachment.get('blurhash')}
          dummy={!useBlurhash}
          className={classNames('media-gallery__preview', {
            'media-gallery__preview--hidden': visible && this.state.loaded,
          })}
        />

        {visible && thumbnail}

        {visible && description && <AltTextBadge description={description} />}

        {visible && badges && (
          <div className='media-gallery__item__badges'>
            {badges}
          </div>
        )}
      </div>
    );
  }

}

const carouselMessages = defineMessages({
  previous: { id: 'media_gallery.carousel.previous', defaultMessage: 'Previous media' },
  next: { id: 'media_gallery.carousel.next', defaultMessage: 'Next media' },
});

// lalafell.org: 5 枚以上の添付を横 1 列に並べる。スマホは指でスワイプ（1 枚ずつ止まる）、
// マウスのある環境では左右のボタンでも送れる。右上に「何枚目 / 全体」を出す
const MediaCarousel = ({ size, children }) => {
  const intl = useIntl();
  const scrollerRef = useRef(null);
  const [position, setPosition] = useState({ index: 0, atStart: true, atEnd: false });

  const updatePosition = useCallback(() => {
    const scroller = scrollerRef.current;

    if (!scroller) {
      return;
    }

    // 中心が表示域の中心にいちばん近いものを「いま見ている 1 枚」とする（同じ距離なら前のもの）
    const center = scroller.scrollLeft + scroller.clientWidth / 2;
    let index = 0;
    let best = Infinity;

    Array.from(scroller.children).forEach((item, i) => {
      const distance = Math.abs(item.offsetLeft + item.offsetWidth / 2 - center);

      if (distance < best) {
        best = distance;
        index = i;
      }
    });

    setPosition({
      index,
      atStart: scroller.scrollLeft <= 1,
      atEnd: scroller.scrollLeft + scroller.clientWidth >= scroller.scrollWidth - 1,
    });
  }, []);

  useEffect(() => {
    updatePosition();
  }, [updatePosition, size]);

  const scrollToIndex = useCallback((index) => {
    const scroller = scrollerRef.current;
    const item = scroller?.children[index];

    if (!scroller || !item) {
      return;
    }

    scroller.scrollTo({
      left: item.offsetLeft - (scroller.clientWidth - item.offsetWidth) / 2,
      behavior: reduceMotion ? 'auto' : 'smooth',
    });
  }, []);

  const handlePrevious = useCallback((e) => {
    e.stopPropagation();
    scrollToIndex(Math.max(0, position.index - 1));
  }, [scrollToIndex, position.index]);

  const handleNext = useCallback((e) => {
    e.stopPropagation();
    scrollToIndex(Math.min(size - 1, position.index + 1));
  }, [scrollToIndex, position.index, size]);

  return (
    <>
      <div className='media-gallery__carousel' ref={scrollerRef} onScroll={updatePosition} tabIndex={0}>
        {children}
      </div>

      {!position.atStart && (
        <button type='button' className='media-gallery__carousel-button media-gallery__carousel-button--previous' onClick={handlePrevious} aria-label={intl.formatMessage(carouselMessages.previous)} title={intl.formatMessage(carouselMessages.previous)}>
          <Icon id='chevron-left' icon={ChevronLeftIcon} />
        </button>
      )}

      {!position.atEnd && (
        <button type='button' className='media-gallery__carousel-button media-gallery__carousel-button--next' onClick={handleNext} aria-label={intl.formatMessage(carouselMessages.next)} title={intl.formatMessage(carouselMessages.next)}>
          <Icon id='chevron-right' icon={ChevronRightIcon} />
        </button>
      )}

      <span className='media-gallery__carousel-counter' aria-hidden='true'>{position.index + 1} / {size}</span>
    </>
  );
};

MediaCarousel.propTypes = {
  size: PropTypes.number.isRequired,
  children: PropTypes.node,
};

class MediaGallery extends PureComponent {

  static propTypes = {
    sensitive: PropTypes.bool,
    media: ImmutablePropTypes.list.isRequired,
    lang: PropTypes.string,
    size: PropTypes.object,
    height: PropTypes.number.isRequired,
    onOpenMedia: PropTypes.func.isRequired,
    defaultWidth: PropTypes.number,
    cacheWidth: PropTypes.func,
    visible: PropTypes.bool,
    autoplay: PropTypes.bool,
    onToggleVisibility: PropTypes.func,
    matchedFilters: PropTypes.arrayOf(PropTypes.string),
  };

  state = {
    visible: this.props.visible !== undefined ? this.props.visible : (displayMedia !== 'hide_all' && !this.props.sensitive || displayMedia === 'show_all'),
    width: this.props.defaultWidth,
  };

  componentDidMount () {
    window.addEventListener('resize', this.handleResize, { passive: true });
  }

  componentWillUnmount () {
    window.removeEventListener('resize', this.handleResize);
  }

  componentDidUpdate (prevProps) {
    if (!is(prevProps.media, this.props.media) && this.props.visible === undefined) {
      this.setState({ visible: displayMedia !== 'hide_all' && !this.props.sensitive || displayMedia === 'show_all' });
    } else if (!is(prevProps.visible, this.props.visible) && this.props.visible !== undefined) {
      this.setState({ visible: this.props.visible });
    }
  }

  handleResize = debounce(() => {
    if (this.node) {
      this._setDimensions();
    }
  }, 250, {
    trailing: true,
  });

  handleOpen = (e) => {
    e.preventDefault();
    if (this.props.onToggleVisibility) {
      this.props.onToggleVisibility();
    } else {
      this.setState({ visible: !this.state.visible });
    }
  };

  handleClick = (index) => {
    this.props.onOpenMedia(this.props.media, index, this.props.lang);
  };

  handleRef = c => {
    this.node = c;

    if (this.node) {
      this._setDimensions();
    }
  };

  _setDimensions () {
    const width = this.node.offsetWidth;

    // offsetWidth triggers a layout, so only calculate when we need to
    if (this.props.cacheWidth) {
      this.props.cacheWidth(width);
    }

    this.setState({
      width: width,
    });
  }

  isFullSizeEligible() {
    const { media } = this.props;
    return media.size === 1 && media.getIn([0, 'meta', 'small', 'aspect']);
  }

  render () {
    const { media, lang, sensitive, defaultWidth, autoplay, matchedFilters, showSpoilerButton } = this.props;
    const { visible } = this.state;
    const width = this.state.width || defaultWidth;

    let children;

    const style = {};

    if (this.isFullSizeEligible()) {
      style.aspectRatio = `${this.props.media.getIn([0, 'meta', 'small', 'aspect'])}`;
    } else {
      style.aspectRatio = '3 / 2';
    }

    const size     = media.size;
    const uncached = media.every(attachment => attachment.get('type') === 'unknown');

    if (this.isFullSizeEligible()) {
      children = <Item standalone autoplay={autoplay} onClick={this.handleClick} attachment={media.get(0)} lang={lang} displayWidth={width} visible={visible} />;
    } else {
      children = media.map((attachment, i) => <Item key={attachment.get('id')} autoplay={autoplay} onClick={this.handleClick} attachment={attachment} index={i} lang={lang} size={size} displayWidth={width} visible={visible || uncached} />);
    }

    // lalafell.org: 5 枚以上は横 1 列（全体の高さは 4 枚のときの格子と同じ 3:2）
    const carousel = !this.isFullSizeEligible() && isCarouselSize(size);

    if (carousel) {
      children = <MediaCarousel size={size}>{children}</MediaCarousel>;
    }

    return (
      <div className={classNames(`media-gallery media-gallery--layout-${size}`, { 'media-gallery--carousel': carousel })} style={style} ref={this.handleRef}>
        {children}

        {(!visible || uncached) && <SpoilerButton uncached={uncached} sensitive={sensitive} onClick={this.handleOpen} matchedFilters={matchedFilters} />}

        {showSpoilerButton && (
          <div className='media-gallery__actions'>
            <IconButton
              icon={EyeSlashIcon}
              size='xs'
              expandHitArea={3}
              variant='onMedia'
              className='media-gallery__actions__pill'
              onClick={this.handleOpen}
            >
              {visible
                ? <FormattedMessage id='media_gallery.hide' defaultMessage='Hide' />
                : <FormattedMessage
                    id='content_warning.media.show_short'
                    defaultMessage='Show media'
                  />
              }
            </IconButton>
          </div>
        )}
      </div>
    );
  }

}

export default MediaGallery;
