import { loadLocale } from '@/legacy/mastodon/locales';
import main from '@/legacy/mastodon/main';
import { loadPolyfills } from '@/legacy/mastodon/polyfills';

loadPolyfills()
  .then(loadLocale)
  .then(main)
  .catch((e: unknown) => {
    console.error(e);
  });
