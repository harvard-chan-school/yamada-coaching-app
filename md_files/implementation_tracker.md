# Implementation Tracker — yamada_coaching_app (iOS SwiftUI)

> SSOT: `md_files/uiux_specs/uiux_spec_v3_0.md`
> Last updated: 2026-02-17
> BUILD: SUCCEEDED | Tests: 43/43 pass (Unit: 32, Snapshot: 11) | Warnings: 0
> Swiftファイル: ~45, コード行: ~5,500

---

## Feature Implementation Matrix

凡例: `-` 未着手 / `Partial` 一部実装 / `Done` 完了 / `N/A` 該当なし

| # | Feature (v3.0 SSOT) | Spec Section | Model | View | ViewModel | API接続 | MockData | SnapshotTest | Events | テスト | 備考 |
|---|---------------------|-------------|-------|------|-----------|---------|----------|-------------|--------|-------|------|
| **F01** | App Shell (Tab/Navigation) | §3 | Done | Done | N/A | N/A | N/A | - | N/A | - | 4-tab, RootView |
| **F02** | Onboarding 7-step | §2 | Done | Done | - | - | - | Done | - | - | 全7ステップUI完成: Welcome/Profile/Goal/CoachIntro/MealLog/Habit/Notification |
| **F03** | Home: Greeting | §3.1 | Done | Done | Done | - | Done | Done | - | - | |
| **F04** | Home: Morning/Evening Bookend | §3.2 | Done | Done | Done | - | Done | Done | - | - | |
| **F05** | Home: Focus Card (6 types) | §3.3 | Done | Done | Done | - | Done | Done | - | - | coach_feedback/habit/celebration/recovery/suggestion/narrative |
| **F06** | Home: Active Habits List | §5 | Done | Done | Done | - | Done | Done | - | - | チェックマーク表示のみ、完了アクション未接続 |
| **F07** | Home: Evidence Hint (Layer 1) | §1.7/§10D | Done | Done | Done | - | Done | Done | - | - | タップ→Layer 2展開未実装 |
| **F08** | Home: Proactive Suggestion | §6 | Done | Done | Done | - | Done | Done | - | - | 3パターン対応 (context_aware/anticipatory/preventive) |
| **F09** | Home: Identity Reinforcement | §5.2 | Done | Done | Done | - | Done | Done | - | - | phase別ラベル (introduction/growth/reinforcement) |
| **F10** | Home: Rewards Wallet | §5.4 | Done | Done | Done | - | Done | Done | - | - | ポイント + ストリーク + バッジチップ |
| **F11** | Home: Skeleton Loading | §3 | N/A | Done | Done | - | - | - | - | - | HomeViewModel.isLoading 連動、エラー表示も実装 |
| **F12** | Chat: Message Bubbles | §4.1 | Done | Done | Done | - | Done | Done | - | - | user/coach/system + authority hint |
| **F13** | Chat: Input Bar | §4.2 | N/A | Done | Done | - | N/A | Done | - | - | テキスト送信 + disable制御。写真/音声は後日 |
| **F14** | Chat: Typing Indicator | §4.3 | N/A | Done | Done | - | Done | - | - | - | 3ドット bounce + 0.8s遅延 split message対応 |
| **F15** | Chat: Quick Replies | §4.4 | Done | Done | Done | - | Done | - | - | - | 横スクロールチップ + タップ自動送信 |
| **F16** | Chat: Evidence Card (Layer 2) | §1.7/§10D | Done | Done | Done | - | - | - | - | - | Bottom sheet + ドット表示(Strong/Moderate/Emerging) |
| **F17** | Chat: Safety Disclaimer | §4.6 | Done | Done | N/A | - | - | - | - | - | 上部に AI disclaimer + elevated時の追加表示 |
| **F18** | Chat: History Loading | §4 | Done | Done | Done | - | Done | - | - | - | ChatViewModel MVVM化完了 |
| **F19** | MealLog: Mode Picker (3 modes) | §7 | Done | Done | Done | N/A | N/A | Done | - | - | Photo/Voice/Search 切替。MealLogViewModel MVVM化完了 |
| **F20** | MealLog: Camera/Gallery | §7.1 | Done | Done | Done | Done | Done | - | - | - | PhotosPicker接続。カメラボタンUI。analyzeMealImage API接続 |
| **F21** | MealLog: Voice Input | §7.2 | - | Done | - | - | - | - | - | - | UI完成、SFSpeechRecognizer接続は後日 |
| **F22** | MealLog: Text Search | §7.3 | Done | Done | Done | Done | Done | - | - | Done | FoodSearchResultsView + debounce検索 + USDA API searchFood |
| **F23** | MealLog: SSE Progress | §7.4 | Done | Done | Done | - | Done | - | - | Done | 4ステージ進捗表示(scan→analyze→match→calc) + mock simulation |
| **F24** | MealLog: Nutrition Result | §7.5 | Done | Done | Done | - | Done | - | - | Done | Dish accordion + NutritionSummaryCard + ingredient breakdown |
| **F25** | MealLog: Confirmation Flow | §7.6 | Done | Done | Done | - | Done | - | - | - | "Looks good!" + "Try again" ボタン。confirmMeal → resetState |
| **F26** | Journey: Today Snapshot | §8.1 | Done | Done | Done | - | Done | Done | - | - | Meals/Habits進捗カード + コーチノート + カロリー + マクロ |
| **F27** | Journey: Weekly Trends | §8.2 | Done | Done | Done | - | Done | Done | - | - | DayDots + ストリーク + Win/Tip + 体重トレンド |
| **F28** | Journey: My Story | §8.3 | Done | Done | Done | - | Done | Done | - | - | StoryChapter + Milestone (達成/進行中) |
| **F29** | Journey: Science Library (Layer 3) | §1.7/§10D | Done | Done | N/A | - | Done | - | - | - | ScienceLibraryView: ドメインフィルタ + 検索 + EvidenceStrength |
| **F30** | Settings: Profile | §9.1 | - | Done | - | - | - | Done | - | - | ProfileEditView: 名前/年齢/身長/体重/目標/活動量 |
| **F31** | Settings: Coach Memory | §9.2 | Done | Done | - | - | Done | Done | - | - | CoachMemoryView: カテゴリ別アイテム表示 |
| **F32** | Settings: Notifications | §9.3 | N/A | Done | - | - | N/A | Done | - | - | NotificationSettingsView: Toggle + Quiet Hours |
| **F33** | Settings: Science Library | §9.4 | Done | Done | N/A | - | Done | Done | - | - | F29と統合 (ScienceLibraryView) |
| **F34** | Settings: Privacy & Data | §9.5 | N/A | Done | - | - | N/A | Done | - | - | PrivacyDataView: Export/Delete/Policy + AI Disclosure |
| **F35** | Celebration 3-Tier | §5.3 | N/A | Done | Done | - | Done | - | - | - | Confetti + overlay + haptics。FocusCard celebration → auto-trigger |
| **F36** | Trust Calibration | §6.1 | Done | - | - | - | Done | - | - | - | Model定義済み (trustStage) |
| **F37** | Event Sourcing | §11 | Done | N/A | N/A | Done | N/A | N/A | - | Done | EventLogger + バッチ送信 + 指数バックオフ。各画面のイベント接続は個別Feature実装時 |
| **F38** | Auth: JWT Flow | §12 | Done | - | - | Done | N/A | N/A | N/A | Done | JWT refresh rotation + 401自動リトライ + sessionExpired→ログアウト |
| **F39** | Local DB (GRDB) | - | Done | N/A | N/A | N/A | N/A | N/A | N/A | Done | DatabaseManager + キャッシュ(stale-while-revalidate) + イベントキュー。13テスト |
| **F40** | Meal Analysis API統合 | §7 | Done | N/A | N/A | Done | N/A | N/A | - | Done | analyzeMealImage (multipart) + searchFood (retrieve) API メソッド。MealAnalysisTests 5テスト |
| **F41** | Push Notifications | §10 | - | - | - | - | - | - | - | - | 未着手 |
| **F42** | Live Activity / Widget | §10 | - | - | - | - | - | - | - | - | 未着手 |
| **F43** | Accessibility (WCAG 2.2) | §13 | - | Partial | - | N/A | N/A | - | N/A | - | 一部 accessibilityAddTraits |
| **F44** | Dark Mode | §14 | - | - | - | N/A | N/A | - | N/A | - | 未着手 |

---

## Progress Summary

| カテゴリ | 完了 | 一部実装 | 未着手 | 合計 |
|---------|------|---------|-------|------|
| Model定義 | 27 | 1 | 16 | 44 |
| View実装 | 26 | 1 | 17 | 44 |
| ViewModel | 19 | 0 | 25 | 44 |
| API接続 | 6 | 0 | 38 | 44 |
| MockData | 21 | 0 | 23 | 44 |
| SnapshotTest | 11 | 0 | 33 | 44 |
| テスト | 6 | 0 | 38 | 44 |
| イベント接続 | 0 | 0 | 44 | 44 |

**全体進捗: ~35%** (Phase 1-5 View実装完了。Phase 6 Polish & Platform へ)

---

## 推奨実装順序

### Phase 1: Core Infrastructure (必須基盤) ✅
1. F39: Local DB (GRDB) — オフラインキャッシュの基盤
2. F38: Auth JWT Flow — API接続の前提
3. F37: Event Sourcing 完成 — 全画面のイベント送信基盤

### Phase 2: Home Screen 完成 ✅
4. F08: Proactive Suggestion View
5. F09: Identity Reinforcement View
6. F10: Rewards Wallet View
7. F11: Skeleton Loading 接続
8. F35: Celebration 3-Tier トリガー接続
9. Home全体のAPI接続 + キャッシュ制御

### Phase 3: Chat Experience ✅
10. F14: Typing Indicator
11. F15: Quick Replies View
12. F16: Evidence Card (Layer 2) 展開
13. F17: Safety Disclaimer 表示
14. Chat全体のAPI接続

### Phase 4: Meal Log (最重要機能) ✅
15. F20: Camera/Gallery 接続 (PhotosPicker)
16. F21: Voice Input — UI完成、SFSpeechRecognizer後日
17. F22: USDA Text Search (debounce + API)
18. F23: SSE Progress Display (4ステージ)
19. F24: Nutrition Result Accordion (dish/ingredient)
20. F25: Confirmation Flow
21. F40: Meal Analysis API 統合 (multipart + retrieve)

### Phase 5: Journey & Settings ← 次
22. F26-28: Journey 3タブ実装
23. F29: Science Library (Evidence Layer 3)
24. F30-34: Settings 全サブ画面

### Phase 6: Polish & Platform
25. F02: Onboarding 各ステップ完成
26. F41-42: Push Notifications / Live Activity / Widget
27. F43: Accessibility 包括対応
28. F44: Dark Mode

---

## Change Log

| Date | Changes |
|------|---------|
| 2026-02-17 | 初版作成。28 Swiftファイル, 2,801行, 11テスト |
| 2026-02-17 | Phase 1 完了: F38 Auth JWT (refresh+401リトライ), F37 Event Sourcing (バッチ送信), F39 Local DB確認。38テスト |
| 2026-02-17 | Phase 2 進行: F08 ProactiveSuggestion, F09 IdentityReinforcement, F10 RewardsWallet, F35 Celebration 3-Tier。38テスト |
| 2026-02-17 | Phase 3 完了: F14-F18 Chat全コンポーネント (Typing/QuickReply/Evidence/Safety/History)。ChatViewModel MVVM化。38テスト |
| 2026-02-17 | Phase 4 完了: F19-F25+F40 MealLog全機能。MealAnalysisModels, MealLogViewModel, SSEProgress, NutritionResult, FoodSearch, API統合。43テスト |
| 2026-02-17 | Phase 5 完了: F26-F34 Journey全3タブ + Settings全サブ画面。JourneyModels, JourneyViewModel, TodaySnapshot/WeeklyTrends/MyStory, ScienceLibrary, CoachMemory, Notifications, Privacy。43テスト |
| 2026-02-17 | Phase 6 進行: F02 Onboarding全7ステップUI完成。Profile入力/Goal選択/Coach紹介/MealLog案内/Habit選択/通知説明。43テスト |
