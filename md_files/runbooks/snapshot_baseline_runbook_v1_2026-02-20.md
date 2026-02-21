# Snapshot Baseline Runbook v1 (2026-02-20)

## 1. Purpose
- Snapshot baseline の更新を「意図的変更のみ」に限定し、false-green を防止する。
- PR/merge queue の blocking gate で再現可能な手順に統一する。

## 2. Preconditions
- `xcodegen`, `xcodebuild`, `swift-format`, `xcpretty` (optional) が利用可能。
- ローカルの作業ディレクトリに未レビューの snapshot 以外の変更が混在していないこと。

## 3. Baseline Update Flow
1. 現在の差分を確認する。
```bash
git status --short Tests/SnapshotTests Tests/SnapshotTests/__Snapshots__
```
2. 対象テストのみを実行して差分を再現する。
```bash
./scripts/build.sh test --only-testing YamadaCoachAppSnapshotTests
```
3. 変更が仕様に合致することを確認後、record mode を明示して再記録する。
```bash
SNAPSHOT_RECORD=1 ./scripts/build.sh test --only-testing YamadaCoachAppSnapshotTests
```
4. 同じテストを record mode なしで再実行し、回帰がないことを確認する。
```bash
./scripts/build.sh test --only-testing YamadaCoachAppSnapshotTests
```
5. 全体テストと lint/format を通す。
```bash
make lint
make format
make test
```

## 4. Review Checklist
- baseline更新は UI/UX 仕様 (`md_files/uiux_specs/uiux_spec_v3_0.md`) と整合しているか。
- 時刻・locale・Dynamic Type 依存の非決定要素が混入していないか。
- 意図しない大量更新（例: unrelated screen 画像更新）が含まれていないか。

## 5. Failure Handling
- `make test` で snapshot mismatch が残る場合:
  - `Tests/SnapshotTests/SnapshotTestConfig.swift` の固定値設定を確認。
  - `SNAPSHOT_RECORD=1` を外して再実行し、drift が安定するまで修正。
- CI でのみ失敗する場合:
  - `XCODE_TEST_DESTINATION` 差分、シミュレータ runtime 差分を確認。
  - failure artifact の `xcresult` とスクリーンショットを比較。

## 6. Audit Artifacts
- 推奨保存物:
  - failing/passing の `xcresult`
  - 更新した `__Snapshots__` 画像一覧
  - 仕様差分への参照リンク
