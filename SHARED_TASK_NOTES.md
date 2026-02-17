# SHARED_TASK_NOTES — Yamada Coaching App 自律開発タスクキュー

> このファイルはOpenClawの自律開発ループが参照するSSOT。
> 各イテレーションの開始時にこのファイルを読み、`current_task` を実装する。
> 完了したらステータスを `done` に更新し、次のタスクの `status` を `current` に変更する。

## Rules
1. 1タスク = 1イテレーション。完了するまで次に進まない。
2. 各タスク完了時に必ず `./scripts/build.sh test` を実行し全パスを確認。
3. テスト失敗時はその場で修正。3回失敗したらスキップしてユーザーに報告。
4. `implementation_tracker.md` も同時に更新する。
5. commit/push は絶対にしない。

## Context from Last Session
- Phase 1-5 View実装完了、Phase 6 Onboarding完了
- 43/43テストパス、ビルド成功、Warning 0
- 全体進捗: ~35%
- 主要ギャップ: API接続 (6/44), Events接続 (0/44), ViewModel (19/44)

---

## Task Queue

### Priority A: 残りのView層 + ViewModel (Phase 6 完了)

| ID | Task | Status | Notes |
|----|------|--------|-------|
| T01 | F41: Push Notifications — UNUserNotificationCenter接続、トークン管理、通知設定UI接続 | current | Model + View + ViewModel + テスト |
| T02 | F42: Live Activity / Widget — ActivityKit + WidgetKit基盤、WidgetBundle、TimelineProvider | pending | |
| T03 | F43: Accessibility — VoiceOver対応、Dynamic Type、Reduced Motion、最小タップ領域44pt | pending | 全画面横断 |
| T04 | F44: Dark Mode — Color Asset Catalog、semantic colors、全画面対応確認 | pending | |

### Priority B: ViewModel接続 (残り25個)

| ID | Task | Status | Notes |
|----|------|--------|-------|
| T05 | F02: OnboardingViewModel — ステップ管理、入力バリデーション、完了時API呼び出し | pending | |
| T06 | F30: ProfileEditViewModel — プロフィールCRUD、バリデーション | pending | |
| T07 | F32: NotificationSettingsViewModel — トグル永続化、Quiet Hours管理 | pending | |
| T08 | F34: PrivacyDataViewModel — Export/Delete/データ管理 | pending | |
| T09 | F36: TrustCalibrationViewModel — trustStage管理、progression logic | pending | |
| T10 | F06: ActiveHabitsListViewModel — チェック完了アクション接続 | pending | |
| T11 | F07: EvidenceHintViewModel — Layer1→Layer2展開ロジック | pending | |
| T12 | F21: VoiceInputViewModel — SFSpeechRecognizer接続 | pending | |

### Priority C: API接続 (残り38個 — 主要画面優先)

| ID | Task | Status | Notes |
|----|------|--------|-------|
| T13 | Home API接続 — /state/home 呼び出し、GRDB cache、stale-while-revalidate | pending | F03-F11全体 |
| T14 | Chat API接続 — /chat/send、/chat/history、WebSocket or polling | pending | F12-F18全体 |
| T15 | Journey API接続 — /state/page(journey)、today/weekly/story | pending | F26-F28全体 |
| T16 | Settings API接続 — /memory、/todos、profile CRUD | pending | F30-F34全体 |
| T17 | Onboarding API接続 — /onboarding/complete、初回データ送信 | pending | F02 |

### Priority D: Event Sourcing接続 (0/44)

| ID | Task | Status | Notes |
|----|------|--------|-------|
| T18 | Home Events — screen_view, card_tap, habit_check, celebration_view | pending | EventLogger使用 |
| T19 | Chat Events — message_sent, quick_reply_tap, evidence_card_open | pending | |
| T20 | MealLog Events — photo_taken, voice_start, search_query, meal_confirmed | pending | |
| T21 | Journey Events — tab_switch, chapter_view, milestone_tap | pending | |
| T22 | Settings Events — memory_view, notification_toggle, privacy_action | pending | |
| T23 | Onboarding Events — step_complete, goal_select, habit_select, skip | pending | |

### Priority E: テスト拡充 (現在 43 → 目標 100+)

| ID | Task | Status | Notes |
|----|------|--------|-------|
| T24 | ViewModel Unit Tests — 各ViewModelの主要ロジック | pending | |
| T25 | API Integration Tests — MockURLProtocol使用 | pending | |
| T26 | Snapshot Tests拡充 — 残り33画面 | pending | |
| T27 | Event Logger Tests — バッチ送信、リトライ | pending | |

---

## Iteration Log

| # | Date | Task | Result | Tests | Notes |
|---|------|------|--------|-------|-------|
| 0 | 2026-02-17 | (前回セッション) | Phase 1-6 View完了 | 43/43 | Memo.txt参照 |
