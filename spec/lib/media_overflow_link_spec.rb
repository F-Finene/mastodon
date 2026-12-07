# frozen_string_literal: true

require 'rails_helper'

RSpec.describe MediaOverflowLink do
  describe '.append_for_federation' do
    subject { described_class.append_for_federation(html, status) }

    let(:status) { Fabricate(:status, text: 'たくさん') }
    let(:html) { '<p>たくさん</p>' }
    let(:url) { ActivityPub::TagManager.instance.url_for(status) }

    before { allow(status).to receive(:ordered_media_attachments).and_return(attachments) }

    context 'with 4 attachments' do
      let(:attachments) { Array.new(4) { MediaAttachment.new(type: :image) } }

      it { is_expected.to eq html }
    end

    context 'with 6 images and a video' do
      let(:attachments) { Array.new(6) { MediaAttachment.new(type: :image) } + [MediaAttachment.new(type: :video)] }

      it 'appends a Fedibird-style link to the original post' do
        expect(subject).to eq(
          "<p>たくさん</p><p><span class=\"original-media-link\"><a href=\"#{url}\" target=\"_blank\" rel=\"nofollow noopener\">" \
          "[#{attached(I18n.t('statuses.attached.image', count: 6), I18n.t('statuses.attached.video', count: 1))}]</a></span></p>"
        )
      end
    end

    context 'when the last paragraph only has hashtags' do
      let(:attachments) { Array.new(5) { MediaAttachment.new(type: :image) } }
      let(:html) { '<p>たくさん</p><p><a href="https://cb6e6126.ngrok.io/tags/neko" class="mention hashtag" rel="tag">#<span>neko</span></a> <a href="https://cb6e6126.ngrok.io/tags/inu" class="mention hashtag" rel="tag">#<span>inu</span></a></p>' }

      it 'keeps the hashtags last so they still become the hashtag bar' do
        expect(Nokogiri::HTML5.fragment(subject).children.map { |node| node.text.strip }).to eq ['たくさん', "[#{attached(I18n.t('statuses.attached.image', count: 5))}]", '#neko #inu']
      end
    end

    context 'with an empty text' do
      let(:attachments) { Array.new(5) { MediaAttachment.new(type: :image) } }
      let(:html) { '' }

      it { is_expected.to include('original-media-link', "[#{attached(I18n.t('statuses.attached.image', count: 5))}]") }
    end

    context 'with a remote status' do
      let(:status) { Fabricate(:status, account: Fabricate(:account, domain: 'example.com'), text: 'たくさん') }
      let(:attachments) { Array.new(5) { MediaAttachment.new(type: :image) } }

      it { is_expected.to eq html }
    end
  end

  describe '.remove' do
    it 'removes the link and the paragraph left empty' do
      html = '<p>たくさん</p><p><span class="original-media-link"> <a href="https://example.com/@bob/1">[添付: 6 枚の画像]</a></span></p>'

      expect(described_class.remove(html)).to eq '<p>たくさん</p>'
    end

    it 'removes an inline link and keeps the rest of the paragraph' do
      html = '<p>たくさん<span class="original-media-link"> <a href="https://example.com/@bob/1">[添付: 6 枚の画像]</a></span></p>'

      expect(described_class.remove(html)).to eq '<p>たくさん</p>'
    end

    it 'leaves other html untouched' do
      html = '<p>ふつう <a href="https://example.com">link</a></p>'

      expect(described_class.remove(html)).to equal html
    end
  end

  # 文言はサーバの既定言語（本番は ja で「添付: 6枚の画像 · 1本の動画」）
  def attached(*parts)
    I18n.t('statuses.attached.description', attached: parts.join(' · '))
  end
end
