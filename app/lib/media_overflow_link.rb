# frozen_string_literal: true

# lalafell.org: 添付の多い投稿に付ける「元の投稿へのリンク」（Fedibird と同じ形）。
#
#   <p><span class="original-media-link"><a href="元の投稿">[添付: 6枚の画像]</a></span></p>
#
# - 送る側: 素の Mastodon は先頭 4 枚しか取り込まず残りを黙って捨てるので、5 枚以上の自分の投稿は
#   外へ送る本文（ActivityPub の content）に付ける。DB の本文には入れないので、うちの画面には出ない
# - 受け取る側: 送り手（Fedibird・うち）が付けたリンクは、全部受け取れたときは外し、
#   受け取れなかったときはそのまま使う（うちのリンクは足さない）。判定はクラス名
class MediaOverflowLink
  CLASS_NAME = 'original-media-link'

  # 素の Mastodon が受け取る枚数（上流の Status::MEDIA_ATTACHMENTS_LIMIT）
  STOCK_MASTODON_LIMIT = 4

  class << self
    def append_for_federation(html, status)
      return html unless status.local?

      attachments = status.ordered_media_attachments
      return html if attachments.size <= STOCK_MASTODON_LIMIT

      url = ActivityPub::TagManager.instance.url_for(status)
      return html if url.blank?

      insert_paragraph(html, link_html(url, summary(attachments)))
    end

    def present?(html)
      html.to_s.include?(CLASS_NAME)
    end

    def remove(html)
      return html unless present?(html)

      fragment = Nokogiri::HTML5.fragment(html)

      fragment.css("span.#{CLASS_NAME}").each do |node|
        parent = node.parent
        node.remove
        parent.remove if parent&.name == 'p' && parent.children.all? { |child| child.text? && child.text.strip.empty? }
      end

      fragment.to_html
    end

    private

    def link_html(url, label)
      "<span class=\"#{CLASS_NAME}\"><a href=\"#{ERB::Util.html_escape(url)}\" target=\"_blank\" rel=\"nofollow noopener\">[#{ERB::Util.html_escape(label)}]</a></span>"
    end

    # 文言は Fedibird と同じ statuses.attached（上流にもある）。サーバの既定言語で作る
    def summary(attachments)
      counts = { image: 0, video: 0, audio: 0 }

      attachments.each do |media|
        if media.video?
          counts[:video] += 1
        elsif media.audio?
          counts[:audio] += 1
        else
          counts[:image] += 1
        end
      end

      I18n.with_locale(I18n.default_locale) do
        text = counts.reject { |_, value| value.zero? }.map { |key, value| I18n.t("statuses.attached.#{key}", count: value) }.join(' · ')
        I18n.t('statuses.attached.description', attached: text)
      end
    end

    # 末尾がハッシュタグだけの段落なら、その前に入れる（素の Mastodon の Web UI はそれをハッシュタグバーにするため）
    def insert_paragraph(html, inner_html)
      fragment = Nokogiri::HTML5.fragment(html.to_s)
      paragraph = Nokogiri::HTML5.fragment("<p>#{inner_html}</p>")
      last = fragment.children.reverse.find(&:element?)

      if last && hashtag_only_paragraph?(last)
        last.add_previous_sibling(paragraph)
      else
        fragment.add_child(paragraph)
      end

      fragment.to_html
    end

    def hashtag_only_paragraph?(node)
      return false unless node.name == 'p'

      links = node.css('a')
      links.any? && links.all? { |link| link['class'].to_s.split.include?('hashtag') } && node.text.gsub(/#[^\s#]+/, '').strip.empty?
    end
  end
end
