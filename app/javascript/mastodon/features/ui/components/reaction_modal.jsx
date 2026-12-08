import PropTypes from 'prop-types';

import ImmutablePropTypes from 'react-immutable-proptypes';
import ImmutablePureComponent from 'react-immutable-pure-component';

import { injectIntl } from '@/mastodon/components/intl';
import { QuotedStatus } from '@/mastodon/components/status/quote';

import ReactionPickerContainer from '../../../containers/reaction_picker_container';

class ReactionModal extends ImmutablePureComponent {

  static propTypes = {
    status: ImmutablePropTypes.map.isRequired,
    onReaction: PropTypes.func.isRequired,
    onClose: PropTypes.func.isRequired,
    intl: PropTypes.object.isRequired,
  };

  render () {
    const { status } = this.props;

    return (
      <div className='modal-root__modal reaction-modal'>
        <div className='reaction-modal__container'>
          {/* lalafell.org: 5.0 で status_content などが消えたので、引用と同じカードで投稿の抜粋を出す（押しても開かない） */}
          <div className='reaction-modal__status'>
            <QuotedStatus id={status.get('id')} clamp disableOpen />
          </div>
          <ReactionPickerContainer onPickEmoji={this.props.onReaction} onClose={this.props.onClose} />
        </div>
      </div>
    );
  }

}

export default injectIntl(ReactionModal);
