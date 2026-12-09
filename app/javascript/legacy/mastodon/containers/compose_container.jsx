import { Provider } from 'react-redux';

import { fetchServer } from '@/legacy/mastodon/actions/server';
import { hydrateStore } from '@/legacy/mastodon/actions/store';
import { Router } from '@/legacy/mastodon/components/router';
import Compose from '@/legacy/mastodon/features/standalone/compose';
import { initialState } from '@/legacy/mastodon/initial_state';
import { IntlProvider } from '@/legacy/mastodon/locales';
import { store } from '@/legacy/mastodon/store';

if (initialState) {
  store.dispatch(hydrateStore(initialState));
}

store.dispatch(fetchServer());

const ComposeContainer = () => (
  <IntlProvider>
    <Provider store={store}>
      <Router>
        <Compose />
      </Router>
    </Provider>
  </IntlProvider>
);

export default ComposeContainer;
