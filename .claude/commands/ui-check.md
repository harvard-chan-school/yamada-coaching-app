# UI Check — 全画面を一括キャプチャしてUSST v3.0 SSOTとの整合性を検証

## 手順

1. シミュレータが起動中か確認。起動していなければ boot する。

2. ビルド（エラーがあれば修正して再ビルド）:
   ```bash
   cd /Users/odasoya/yamada_coaching_app
   xcodegen generate
   xcodebuild build \
     -project YamadaCoachApp.xcodeproj \
     -scheme YamadaCoachApp \
     -destination "platform=iOS Simulator,id=$(xcrun simctl list devices booted -j | python3 -c "import json,sys;d=json.load(sys.stdin);[print(x['udid']) for r,ds in d['devices'].items() for x in ds if x['state']=='Booted' and 'iPhone' in x['name']][0]")" \
     -derivedDataPath ./DerivedData \
     CODE_SIGNING_ALLOWED=NO \
     -quiet 2>&1
   ```

3. インストール:
   ```bash
   xcrun simctl install booted ./DerivedData/Build/Products/Debug-iphonesimulator/YamadaCoachApp.app
   ```

4. 全6画面 × 主要バリアントをキャプチャ:

   各画面について以下を実行:
   ```bash
   xcrun simctl terminate booted com.yamadacoach.app 2>/dev/null || true
   sleep 0.5
   xcrun simctl launch booted com.yamadacoach.app --mock-data --screen <screen> --mock-variant <variant>
   sleep 3
   mkdir -p /tmp/yamada_ui
   xcrun simctl io booted screenshot /tmp/yamada_ui/<screen>_<variant>.png
   ```

   キャプチャ対象:
   | # | Screen     | Variant     | ファイル名                  |
   |---|-----------|-------------|---------------------------|
   | 1 | home      | default     | home_default.png          |
   | 2 | home      | celebration | home_celebration.png      |
   | 3 | home      | evening     | home_evening.png          |
   | 4 | chat      | default     | chat_default.png          |
   | 5 | log       | default     | log_default.png           |
   | 6 | journey   | default     | journey_default.png       |
   | 7 | settings  | default     | settings_default.png      |
   | 8 | onboarding| default     | onboarding_default.png    |

5. 各スクリーンショットを **Read ツール** で読み込み、以下を検証:

   ### v3.0 SSOT チェックリスト

   **Home 画面:**
   - [ ] Greeting（時間帯対応テキスト）が表示されている
   - [ ] Morning/Evening Bookend が表示されている
   - [ ] Today's Focus Card が表示されている（card_type ラベル付き）
   - [ ] Active Habits セクション（チェックマーク付きリスト）
   - [ ] Evidence Hint（権威ソース参照テキスト）
   - [ ] Tab Bar に 4つのタブ（Home/Log/Coach/Journey）

   **Chat 画面:**
   - [ ] メッセージバブル（user=右青/coach=左灰）
   - [ ] 入力バー（TextField + 送信ボタン）
   - [ ] 会話履歴が時系列で表示

   **MealLog 画面:**
   - [ ] 3モードピッカー（Photo/Voice/Search）
   - [ ] 各モードの入力UI

   **Journey 画面:**
   - [ ] 3タブピッカー（Today/This Week/My Story）

   **Settings 画面:**
   - [ ] Profile / AI Coach / Notifications / Science / Privacy セクション

   **Celebration バリアント:**
   - [ ] celebration card_type のフォーカスカード
   - [ ] 特別なグリーティング

6. 検証結果をサマリーとして報告する:
   - 合格/不合格の項目リスト
   - 改善が必要な箇所の具体的指摘
   - 次のアクション提案
