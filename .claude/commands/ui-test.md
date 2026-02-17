# UI Test — ユニットテスト + スナップショットテストを実行

## 手順

1. シミュレータが起動中か確認。起動していなければ boot する。

2. Xcodeプロジェクトを再生成:
   ```bash
   cd /Users/odasoya/yamada_coaching_app && xcodegen generate
   ```

3. テストを実行:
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

4. テスト結果を報告:
   - 合格/失敗のテスト数
   - 失敗したテストの詳細
   - スナップショットテストの差分がある場合はパスを報告

5. 失敗がある場合:
   - エラーメッセージを分析
   - 修正案を提示
   - Boris ループ（修正 → 再テスト → 確認）を提案
