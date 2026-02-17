# Verify App — Boris式検証ループ（ビルド + テスト + UI確認）

## 手順

1. Xcodeプロジェクト再生成:
   ```bash
   cd /Users/odasoya/yamada_coaching_app && xcodegen generate
   ```

2. ビルド:
   ```bash
   cd /Users/odasoya/yamada_coaching_app
   xcodebuild build \
     -project YamadaCoachApp.xcodeproj \
     -scheme YamadaCoachApp \
     -destination "platform=iOS Simulator,id=$(xcrun simctl list devices booted -j | python3 -c "import json,sys;d=json.load(sys.stdin);[print(x['udid']) for r,ds in d['devices'].items() for x in ds if x['state']=='Booted' and 'iPhone' in x['name']][0]")" \
     -derivedDataPath ./DerivedData \
     CODE_SIGNING_ALLOWED=NO \
     -quiet 2>&1
   ```
   エラーがあれば修正して再ビルド。

3. テスト実行:
   ```bash
   cd /Users/odasoya/yamada_coaching_app
   xcodebuild test \
     -project YamadaCoachApp.xcodeproj \
     -scheme YamadaCoachApp \
     -destination "platform=iOS Simulator,id=$(xcrun simctl list devices booted -j | python3 -c "import json,sys;d=json.load(sys.stdin);[print(x['udid']) for r,ds in d['devices'].items() for x in ds if x['state']=='Booted' and 'iPhone' in x['name']][0]")" \
     -derivedDataPath ./DerivedData \
     CODE_SIGNING_ALLOWED=NO \
     2>&1
   ```
   失敗があれば修正して再テスト。

4. UI目視確認（Home画面）:
   ```bash
   xcrun simctl install booted ./DerivedData/Build/Products/Debug-iphonesimulator/YamadaCoachApp.app
   xcrun simctl terminate booted com.yamadacoach.app 2>/dev/null || true
   sleep 0.5
   xcrun simctl launch booted com.yamadacoach.app --mock-data --screen home
   sleep 3
   mkdir -p /tmp/yamada_ui
   xcrun simctl io booted screenshot /tmp/yamada_ui/verify_home.png
   ```
   Read ツールでスクリーンショットを確認。

5. 結果サマリー:
   - ビルド: 成功/失敗（warning数）
   - テスト: X件中Y件合格
   - UI: Home画面の表示状態
   - 全て合格なら「All checks passed」と報告
