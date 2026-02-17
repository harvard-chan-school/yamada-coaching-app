# Feature Done Gate — 機能完了前のチェックリスト

## 引数
- `$ARGUMENTS` — Feature ID (例: `F12` or `Chat Message Bubbles`)

## 手順

1. `md_files/implementation_tracker.md` を読み込み、該当Featureの行を特定する。

2. 以下のチェックリストを順に検証する:

### Pre-Check
- [ ] UIUX spec (v3.0) の該当セクションを再確認し、仕様との差異がないか
- [ ] 関連ADRが存在する場合、その決定に準拠しているか

### Code Quality
- [ ] Swift 6 strict concurrency 準拠 (@Sendable, actor isolation)
- [ ] @Observable パターン使用（ObservableObject不使用）
- [ ] 100行超のViewは分割されているか
- [ ] マジックナンバーは YamadaTheme 等に定数化されているか
- [ ] エラーハンドリングは明示的か（暗黙の fallback なし）
- [ ] 未使用 import / コードがないか

### Build & Test
- [ ] `xcodegen generate` 成功
- [ ] `xcodebuild build` 成功 (0 warnings 目標)
- [ ] `xcodebuild test` 全パス
- [ ] 該当FeatureのSnapshotTest追加済み
- [ ] MockDataProvider にデータ追加済み（必要な場合）

### UI Verification
- [ ] `/ui-navigate <screen>` でスクリーンショット取得・目視確認
- [ ] v3.0 SSOT の画面仕様と整合
- [ ] Dynamic Type (大きいフォント) で崩れないか
- [ ] ダークモード対応（F44完了後）

### Integration
- [ ] EventLogger からイベント送信コードが追加されているか（必要な場合）
- [ ] API接続コードがある場合、MockDataフォールバックが機能するか

3. チェックリスト結果に基づき、`md_files/implementation_tracker.md` の該当行を更新する。

4. 結果を報告する:
   - 合格: Feature status を更新済み
   - 不合格: 不合格項目と修正アクションを提示
