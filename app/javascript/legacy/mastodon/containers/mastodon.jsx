import { PureComponent } from 'react';

import { Helmet } from '@unhead/react/helmet';
import { Route } from 'react-router-dom';

import { Provider as ReduxProvider } from 'react-redux';

import { hydrateStore } from '@/legacy/mastodon/actions/store';
import { connectUserStream } from '@/legacy/mastodon/actions/streaming';
import ErrorBoundary from '@/legacy/mastodon/components/error_boundary';
import { FocusTargetProvider } from '@/legacy/mastodon/components/navigation_focus_target';
import { Router } from '@/legacy/mastodon/components/router';
import UI from '@/legacy/mastodon/features/ui';
import { IdentityContext, createIdentityContext } from '@/legacy/mastodon/identity_context';
import { initialState, title as siteTitle } from '@/legacy/mastodon/initial_state';
import { IntlProvider } from '@/legacy/mastodon/locales';
import { store } from '@/legacy/mastodon/store';
import { isProduction } from '@/legacy/mastodon/utils/environment';
import { BodyScrollLock } from '@/legacy/mastodon/features/ui/components/body_scroll_lock';

import { ScrollContext } from './scroll_container/scroll_context';

const title = isProduction() ? siteTitle : `${siteTitle} (Dev)`;

const hydrateAction = hydrateStore(initialState);

store.dispatch(hydrateAction);

export default class Mastodon extends PureComponent {
  identity = createIdentityContext(initialState);

  componentDidMount() {
    if (this.identity.signedIn) {
      this.disconnect = store.dispatch(connectUserStream());
    }
  }

  componentWillUnmount () {
    if (this.disconnect) {
      this.disconnect();
      this.disconnect = null;
    }
  }

  render () {
    return (
      <IdentityContext.Provider value={this.identity}>
        <IntlProvider>
          <ReduxProvider store={store}>
            <ErrorBoundary>
              <Router>
                <ScrollContext>
                  <FocusTargetProvider>
                    <Route path='/' component={UI} />
                  </FocusTargetProvider>
                </ScrollContext>
                <BodyScrollLock />
              </Router>

              <Helmet defaultTitle={title} titleTemplate={`%s - ${title}`} />
            </ErrorBoundary>
          </ReduxProvider>
        </IntlProvider>
      </IdentityContext.Provider>
    );
  }

}
