# Session Handoff — セッション終了時のコンテキスト保存

## 手順

1. 現在のgit状態を確認:
   ```bash
   cd /Users/odasoya/yamada_coaching_app && git status && git log --oneline -3
   ```

2. ビルド・テスト状態を確認:
   ```bash
   cd /Users/odasoya/yamada_coaching_app
   xcodebuild build -project YamadaCoachApp.xcodeproj -scheme YamadaCoachApp \
     -destination "platform=iOS Simulator,id=$(xcrun simctl list devices booted -j | python3 -c "import json,sys;d=json.load(sys.stdin);[print(x['udid']) for r,ds in d['devices'].items() for x in ds if x['state']=='Booted' and 'iPhone' in x['name']][0]")" \
     -derivedDataPath ./DerivedData CODE_SIGNING_ALLOWED=NO -quiet 2>&1
   ```

3. `md_files/handovers/handoff_template.md` をベースに、以下の内容で新しいハンドオフファイルを作成:
   - ファイル名: `md_files/handovers/handoff_YYYY-MM-DD.md`
   - Branch & Commit
   - 本セッションの成果
   - 行った決定（理由付き）
   - 残タスク
   - 既知の問題
   - 変更したファイル一覧
   - 次セッションのコンテキスト

4. `md_files/handovers/session_log.md` の先頭にセッション概要を追加。

5. `md_files/implementation_tracker.md` の Change Log に日付と変更内容を追記。

6. 結果を報告する。
