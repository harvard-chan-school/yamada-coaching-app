# UI Navigate — 特定の画面に遷移してスクリーンショット

## 引数
- `$ARGUMENTS` — 必須: 画面名とオプションのバリアント
  - 形式: `<screen> [variant]`
  - screen: home, chat, log, journey, settings, onboarding
  - variant: default, celebration, evening, onboarding
  - 例: `home celebration`, `chat`, `settings`

## 手順

1. アプリを再起動して指定画面に遷移:
   ```bash
   xcrun simctl terminate booted com.yamadacoach.app 2>/dev/null || true
   sleep 0.5
   xcrun simctl launch booted com.yamadacoach.app --mock-data --screen <screen> --mock-variant <variant>
   ```

2. 3秒待ってスクリーンショット:
   ```bash
   sleep 3
   mkdir -p /tmp/yamada_ui
   xcrun simctl io booted screenshot /tmp/yamada_ui/<screen>_<variant>.png
   ```

3. **Read ツールで画像を読み込み**、UIを目視確認して報告。

## エラー時
- アプリがインストールされていない場合: `/ui-build-run` を先に実行するよう案内
- シミュレータが起動していない場合: `xcrun simctl boot` を実行
