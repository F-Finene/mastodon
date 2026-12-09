# frozen_string_literal: true

# lalafell.org: 5.0 への移行期間のつなぎとして、設定で旧 UI を選んだ人には 4.7.7 のウェブ画面
# （bin/legacy-ui-sync が app/javascript/legacy/ に取り込んだもの）を出す
module LegacyUiHelper
  LEGACY_ENTRYPOINT = 'legacy/entrypoints/application.ts'
  LEGACY_STYLESHEET = 'legacy/styles/application.scss'

  # ウェブ画面を旧 UI で出すか（ログインしていて、外観の設定で旧 UI を選んでいる）
  def use_legacy_web_ui?
    user_signed_in? && current_user.settings['web.legacy_ui'] == true
  end

  # このページが旧 UI のウェブ画面か（shared/_web_app が印を付ける）
  def legacy_web_ui_page?
    content_for?(:legacy_web_ui)
  end

  def web_app_entrypoint
    use_legacy_web_ui? ? LEGACY_ENTRYPOINT : 'application.ts'
  end

  def page_style_tags
    if legacy_web_ui_page?
      vite_stylesheet_tag LEGACY_STYLESHEET, media: 'all', crossorigin: 'anonymous'
    else
      theme_style_tags current_theme
    end
  end
end
