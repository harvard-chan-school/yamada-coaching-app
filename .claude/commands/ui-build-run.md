# UI Build & Run — ビルド→インストール→起動→スクリーンショット

## 引数
- `$ARGUMENTS` — オプション: ターゲット画面名 (home, chat, log, journey, settings, onboarding) とバリアント (default, celebration, evening, onboarding)
  - 例: `home` / `chat celebration` / `log`
  - 未指定時: home default

## 手順

1. 引数をパース:
   - 第1引数 → screen (デフォルト: home)
   - 第2引数 → variant (デフォルト: default)

2. シミュレータが起動中か確認:
   ```bash
   xcrun simctl list devices booted
   ```
   起動していなければ:
   ```bash
   xcrun simctl boot "iPhone 16 Pro"
   open -a Simulator
   sleep 5
   ```

3. Xcodeプロジェクトを再生成してビルド:
   ```bash
   cd /Users/odasoya/yamada_coaching_app
   xcodegen generate
   xcodebuild build \
     -project YamadaCoachApp.xcodeproj \
     -scheme YamadaCoachApp \
     -destination "platform=iOS Simulator,id=$(xcrun simctl list devices booted -j | python3 -c "import json,sys;data=json.load(sys.stdin);[print(d['udid']) for r,devs in data['devices'].items() for d in devs if d['state']=='Booted' and 'iPhone' in d['name']][0]" 2>/dev/null || echo booted)" \
     -derivedDataPath ./DerivedData \
     CODE_SIGNING_ALLOWED=NO \
     -quiet 2>&1
   ```
   ビルドエラーがあれば報告して終了。

4. インストールして起動:
   ```bash
   xcrun simctl install booted ./DerivedData/Build/Products/Debug-iphonesimulator/YamadaCoachApp.app
   xcrun simctl terminate booted com.yamadacoach.app 2>/dev/null || true
   sleep 0.5
   xcrun simctl launch booted com.yamadacoach.app --mock-data --screen <screen> --mock-variant <variant>
   ```

5. 3秒待ってスクリーンショット:
   ```bash
   sleep 3
   mkdir -p /tmp/yamada_ui
   xcrun simctl io booted screenshot /tmp/yamada_ui/<screen>_<variant>_$(date +%Y%m%d_%H%M%S).png
   ```

6. **Read ツールで画像を読み込み**、UIを目視確認して報告する。

## 報告内容
- ビルド結果（成功/失敗、warning数）
- 画面の表示状態
- MockDataの反映状況
- SSOT v3.0 との整合性チェック
