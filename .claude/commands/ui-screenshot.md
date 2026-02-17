# UI Screenshot — シミュレータの現在の画面をキャプチャして目視確認

## 手順

1. シミュレータが起動中か確認する:
   ```bash
   xcrun simctl list devices booted
   ```
   起動中のシミュレータがなければ、ユーザーに報告して終了。

2. スクリーンショットを撮る:
   ```bash
   mkdir -p /tmp/yamada_ui
   xcrun simctl io booted screenshot /tmp/yamada_ui/screenshot_$(date +%Y%m%d_%H%M%S).png
   ```

3. **Read ツールで画像を読み込み**、UIを目視確認する。

4. 確認結果を報告する:
   - 表示されている画面（Home/Chat/Log/Journey/Settings/Onboarding）
   - 各UIコンポーネントの状態（データ表示有無、レイアウト崩れ等）
   - v3.0 SSOT との整合性（不足コンポーネント、デザイン改善点）

## 注意
- スクリーンショットパスは必ず Read ツールで画像として読む
- 複数画面を確認したい場合は `--screen` 引数で画面を切り替えてから再度スクショ
