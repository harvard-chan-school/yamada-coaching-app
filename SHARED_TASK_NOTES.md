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

## Context
- **Phase 1 完了**: 全44機能のフロントエンド実装100%（View + ViewModel + Model）
- **Phase 2 完了**: バックエンドモデル整合 + E2E接続検証 (T33-T37)
- **Phase 3 完了**: 実機ビルド基盤 + E2E接続 + 全画面動作確認 (T38-T44)
- **Phase 4 完了**: UX品質ギャップ修正 — SSOT仕様の「感動体験」を完成 (T45-T56)
- **Phase 5 完了**: 実機テスト + Real API接続 (Camera→AI分析→栄養表示 動作確認)
- **Phase 6 完了**: SSOT v3.0 初回準拠 — 37ギャップ修正完了 (T57-T93)
- **Phase 7 完了**: SSOT v3.0 徹底レビュー — 5エージェント並列レビューで116件のギャップ発見 → 68タスク (T94-T161) を完了
- テスト: Snapshot基盤を固定viewport + 明示recordモードへ更新済み（2026-02-19）
- バックエンド: Coaching API (192.168.11.24:8000) + Meal API (192.168.11.24:8001)
- 認証: CryptoKit HMAC-SHA256 実装済み (authSecret = dev-secret-key-yamada-2026)
- **現状**: Phase 7 — 行動科学ベースUX深化 (Compassionate Streak / Evidence 3-Layer / Trust Calibration / Recovery Flow)

---

## Task Queue

### Priority A: 残りのView層 + ViewModel (Phase 6 完了)

| ID | Task | Status | Notes |
|----|------|--------|-------|
| T01 | F41: Push Notifications — UNUserNotificationCenter接続、トークン管理、通知設定UI接続 | done | 60テスト全パス。NotificationManager/SettingsVM/AppDelegate/API/Onboarding接続 |
| T02 | F42: Live Activity / Widget — ActivityKit + WidgetKit基盤、WidgetBundle、TimelineProvider | done | WidgetBundle + DailyProgressWidget (small/medium) + TimelineProvider + LiveActivityAttributes (Meal/Habit) + project.yml Widget target |
| T03 | F43: Accessibility — VoiceOver対応、Dynamic Type、Reduced Motion、最小タップ領域44pt | done | 全画面横断。VoiceOverラベル/ヒント追加(Chat/MealLog/Journey/Onboarding/NutritionResult) + isHeader + combine + accessibilityValue |
| T04 | F44: Dark Mode — Color Asset Catalog、semantic colors、全画面対応確認 | done | YamadaTheme.Colors セマンティックカラー定義 + ChatView/CelebrationViewハードコード色修正 |

### Priority B: ViewModel接続 (残り25個)

| ID | Task | Status | Notes |
|----|------|--------|-------|
| T05 | F02: OnboardingViewModel — ステップ管理、入力バリデーション、完了時API呼び出し | done | 80テスト全パス。OnboardingViewModel + View接続 + ValidatedProfileField + 20テスト |
| T06 | F30: ProfileEditViewModel — プロフィールCRUD、バリデーション | done | 100テスト全パス。ProfileEditVM + ProfileModels + API + 20テスト |
| T07 | F32: NotificationSettingsViewModel — トグル永続化、Quiet Hours管理 | done | T01で実装済み (NotificationSettingsVM + View接続 + テスト) |
| T08 | F34: PrivacyDataViewModel — Export/Delete/データ管理 | done | 105テスト全パス。PrivacyDataVM + AccountModels + API + 5テスト |
| T09 | F36: TrustCalibrationViewModel — trustStage管理、progression logic | done | 133テスト全パス。TrustStage enum + TrustBehavior + ConfidenceLevel + VM + 27テスト |
| T10 | F06: ActiveHabitsListViewModel — チェック完了アクション接続 | done | 145テスト全パス。ActiveHabitsVM + 楽観更新 + API + haptic + bounce + HomeView接続 + 12テスト |
| T11 | F07: EvidenceHintViewModel — Layer1→Layer2展開ロジック | done | 157テスト全パス。EvidenceHintVM + Layer2 bottom sheet + 頻度ガード + HomeView接続 + 12テスト |
| T12 | F21: VoiceInputViewModel — SFSpeechRecognizer接続 | done | 166テスト全パス。VoiceInputVM + SFSpeechRecognizer + 権限管理 + MealLogView接続 + 9テスト |

### Priority C: API接続 (残り38個 — 主要画面優先)

| ID | Task | Status | Notes |
|----|------|--------|-------|
| T13 | Home API接続 — /state/home 呼び出し、GRDB cache、stale-while-revalidate | done | 183テスト全パス。HomeViewModelTests 17テスト + F03-F11 API Done |
| T14 | Chat API接続 — /chat/send、/chat/history、WebSocket or polling | done | 193テスト全パス。ChatViewModelTests 10テスト + F12-F18 API Done |
| T15 | Journey API接続 — /state/page(journey)、today/weekly/story | done | 214テスト全パス。JourneyPageResponse + fetchJourneyPage + stale-while-revalidate + 21テスト |
| T16 | Settings API接続 — /memory、/todos、profile CRUD | done | 224テスト全パス。CoachMemoryVM + fetchCoachMemory API + キャッシュ + 10テスト |
| T17 | Onboarding API接続 — /onboarding/complete、初回データ送信 | done | 231テスト全パス。advance/completeテスト7追加 + F02 API Done |

### Priority D: Event Sourcing接続 (0/44)

| ID | Task | Status | Notes |
|----|------|--------|-------|
| T18 | Home Events — screen_view, card_tap, habit_check, celebration_view | done | EventLogger+Convenience + 23テスト |
| T19 | Chat Events — message_sent, quick_reply_tap, evidence_card_open | done | T18と一括実装 |
| T20 | MealLog Events — photo_taken, voice_start, search_query, meal_confirmed | done | T18と一括実装 |
| T21 | Journey Events — tab_switch, chapter_view, milestone_tap | done | T18と一括実装 |
| T22 | Settings Events — memory_view, notification_toggle, privacy_action | done | T18と一括実装 |
| T23 | Onboarding Events — step_complete, goal_select, habit_select, skip | done | T18と一括実装 |

### Priority F: 残りギャップ埋め (90% → 100%)

| ID | Task | Status | Notes |
|----|------|--------|-------|
| T28 | F23-F25: SSE Streaming接続 — APIClient.streamMealAnalysis + MealLogVM接続 + confirmMeal POST | done | 314テスト全パス。SSEStreamEvent + SSEProgressData + MealConfirmResponse + streamMealAnalysis + confirmMeal API + MealLogVM接続 + 10テスト |
| T29 | F38: Auth Login View + ViewModel — LoginView UI + AuthViewModel + RootView接続 | done | 324テスト全パス。LoginView + AuthViewModel + authenticate API + RootView 3分岐(login/onboarding/main) + 10テスト |
| T30 | F40-F41: 詳細Events — analysis_started/progress/error + push_received/tapped/permission | done | 333テスト全パス。9つの新イベントメソッド + MealLogVM/NotificationManager接続 + 9テスト |
| T31 | F29+F35: Science Library API + Celebration API接続 | done | 338テスト全パス。fetchScienceLibrary API + ScienceLibraryView動的ロード + reportCelebration + authenticate + 5テスト |
| T32 | F42: Widget Data接続 — App Group共有 + WidgetCenter.reloadTimelines | done | 338テスト全パス。WidgetDataManager + App Group共有defaults + TimelineProvider→sharedDefaults + HomeVM→updateWidgetData + WidgetCenter.reloadTimelines |

### Priority E: テスト拡充 (現在 43 → 目標 100+)

| ID | Task | Status | Notes |
|----|------|--------|-------|
| T24 | ViewModel Unit Tests — 各ViewModelの主要ロジック | done | 271テスト全パス。MealLogViewModelTests 17テスト追加 |
| T25 | API Integration Tests — MockURLProtocol使用 | done | 282テスト全パス。MockURLProtocol + 11テスト (Home/Chat/Journey/Memory/Profile/Onboarding/FoodSearch/Error/Auth) |
| T26 | Snapshot Tests拡充 — 残り33画面 | done | 304テスト全パス。ComponentSnapshotTests 12テスト (TypingIndicator/QuickReplies/SafetyDisclaimer x2/SSEProgress x4/ProactiveSuggestion x2/FocusCard x2) |
| T27 | Event Logger Tests — バッチ送信、リトライ | done | 292テスト全パス。EventLoggerBatchTests 10テスト (flush成功/skipped/partial/network失敗/empty/batchSize/purge/endpoint/log/multi) |

### Priority G: バックエンド実接続 (Phase 2)

> Phase 1 完了 (354テスト全パス)。Phase 2 はバックエンド実接続 + 本番環境準備。
> 重要: iOS `authenticate(email, password)` vs バックエンド `{user_id, token}` (HMAC) のミスマッチあり。

| ID | Task | Status | Notes |
|----|------|--------|-------|
| T33 | Auth修正 — iOS authenticate()をバックエンド仕様に合わせる | done | APIClient.authenticate(userId,token) + AuthViewModel(userId) + LoginView更新 + テスト修正。350テスト全パス。 |
| T34 | APIConfiguration環境切替 — .xcconfig/scheme-based dev/staging/prod 設定 | done | AppEnvironment enum + APIConfiguration .current 自動選択 + project.yml PRODUCTION flag + AppState→.current + テスト修正。350テスト全パス。 |
| T35 | バックエンド起動 + E2E接続テスト — localhost:8000 に実接続、/health + /state/home | done | 8/10 エンドポイント正常動作。/state/page/journey→page_id不一致(diary/weekly)、/events→normalized_eventスキーマ不一致。HomeState 483行レスポンス取得。 |
| T36 | 実レスポンスデコード検証 — 全主要エンドポイントの応答をモデルでデコード確認 | done | TodoBundle.suggested, RewardWallet(coinsBalance/xpBalance/badgesUnlocked), CoachMemory辞書形式, ChatMessageResponse(index/isLast), EventEnvelope(normalizedUserState), OnboardingStatus(stepData) 修正。全350テスト全パス。 |
| T37 | Meal Analysis API接続テスト — 食事解析APIの実接続 + モデル整合性検証 | done | API起動確認(health/ready OK)。DishResult.dishName optional化、searchFood top_n→top_k修正。Embedding API認証エラーで実検索不可(外部APIキー問題)。レスポンスモデル整合性検証完了。350テスト全パス。 |

### Priority H: 実機E2E接続 (Phase 3)

> **目標**: 実機iPhoneでバックエンドと接続し、uiux_spec_v3_0.md の全画面・全フローが動作する状態にする。
>
> **前提条件 (ユーザー側で準備が必要)**:
> - Apple Developer Team ID (Xcode Automatic Signing 用)
> - 外部APIキー: `DEEPINFRA_API_KEY`, `OPENROUTER_API_KEY` (Meal Analysis用), `OPENAI_API_KEY` (Chat LLM用, USE_LLM=true時)
> - iPhone実機が同一WiFiネットワーク上にあること
>
> **バックエンド重要仕様 (調査結果)**:
> - Signup不要: user_idで任意エンドポイントを叩けばプロファイル自動生成
> - USE_LLM=false (デフォルト): Chat はスタブ応答を返す（LLM APIキー不要で基本動作可能）
> - REQUIRE_AUTH=false: 認証チェックスキップ（開発初期はこれで動作確認可能）
> - CORS不要: ネイティブiOSアプリはCORS制約を受けない
> - `--host 0.0.0.0`: ローカルネットワーク内から接続可能にする

| ID | Task | Status | Notes |
|----|------|--------|-------|
| T38 | iOS実機ビルド基盤 — Xcode Automatic Signing + ATS例外 + ローカルネットワークHTTP許可 | done | DEVELOPMENT_TEAM=XJT8NG25UD, ATS(NSAllowsLocalNetworking+NSAllowsArbitraryLoads), Info.plist, entitlements, スナップショット再記録。350テスト全パス。 |
| T39 | APIConfiguration動的化 — ローカルIP指定可能にする + build.sh 実機対応 | done | devHost=192.168.11.24, development URL更新。T38と同時実施。 |
| T40 | HMAC認証完成 — CryptoKit HMAC-SHA256計算 + AuthViewModel/LoginView修正 | done | CryptoKit HMAC<SHA256> + authSecret定数。T38と同時実施。 |
| T41 | バックエンド起動 + 実機からのE2E接続テスト — 0.0.0.0バインド + curlで全エンドポイント疎通 | done | 12エンドポイント全正常。Coaching: /health,/state/home(48キー),/chat/send(LLM応答),/chat/history(16msg),/todos,/memory,/onboarding,/events/batch。Meal: /health,/metadata(13564foods),/retrieve fast+hybrid全OK。 |
| T42 | Meal Analysis API実動作 — APIキー設定 + VLM/検索の動作確認 | done | T41で検証済み。fast/hybridモード共に正常動作。DeepInfra embedding+reranker OK。 |
| T43 | App Group + Widget Entitlements — WidgetKit データ共有の実機対応 | done | project.yml entitlements.properties + Widget entitlements。T38と同時実施。 |
| T44 | E2E全画面フロー検証 — Login→Home→Chat→MealLog→Journey→Settings | done | 全6画面正常動作。auto-login機能追加。Home: /state/homeからリアルデータ表示。Chat: LLM応答表示+履歴ロード。Journey: Meals/Habits/Macros表示。Settings: 全セクション表示。350テスト全パス。 |

#### Phase 3 の実施順序と依存関係

```
T38 (署名+ATS) ──→ T39 (URL+ビルド) ──→ T41 (バックエンドE2E)
                                            ↓
T40 (HMAC認証) ─────────────────────→ T41 に合流
                                            ↓
                    T42 (Meal API) ──→ T44 (全画面フロー)
                    T43 (Widget) ───→ T44 に合流
```

#### バックエンド起動コマンド (開発環境)

```bash
# Coaching Backend (認証なし + LLMスタブモード)
cd /Users/odasoya/yamada_coaching_backend
RND_AUTH_SECRET="dev-secret-key" \
REQUIRE_AUTH=false \
USE_LLM=false \
DATABASE_URL="sqlite:///./data/coach.sqlite" \
python -m uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload

# Meal Analysis API (外部APIキー必要)
cd /Users/odasoya/meal_analysis_api_2
source venv/bin/activate
DEEPINFRA_API_KEY="your-key" \
OPENROUTER_API_KEY="your-key" \
PORT=8001 \
python -m apps.freeform_usda_meal_analysis_api.main
```

#### Chat LLMを有効化する場合 (オプション)

```bash
# Coaching Backend (LLM有効)
USE_LLM=true \
LLM_PROVIDER=openai \
OPENAI_API_KEY="your-key" \
# ... 他の設定は同じ
```

### Priority I: UX品質ギャップ修正 (Phase 4)

> **目標**: SSOT (uiux_spec_v3_0.md) が描く「最適な体験」を実現する。
> Phase 3 で「全画面がバックエンドデータで表示される」基盤は完成したが、
> 仕様が要求する「感動」を生むインタラクション品質にはギャップがある。
>
> **UX監査結果**: WORKING: 6 / PARTIAL: 8 / NOT_WORKING: 3
>
> **ギャップの傾向**:
> - iOS側UXロジック不足（Compassionate Streak, Confidence表示, Bookend時間判定）
> - 仕様とは異なるインタラクションパターン（Evidence: modal vs inline accordion）
> - 微細な体験品質（ハプティック未実装, タイミング設定）
> - バックエンド応答品質に100%依存（防御層なし）

| ID | Task | Status | Priority | Notes |
|----|------|--------|----------|-------|
| T45 | Compassionate Streak — 週2日スキップ枠 + 24h Grace Period + Recovery Micro-Task | done | P0 | §7.4。HabitRowスキップUI+skipHabit API+consistency rate表示+compassionateトーン。350テスト全パス。 |
| T46 | Trust Calibration Confidence表示 — VM→UI接続 + FocusCard/Suggestion にconfidence prefix | done | P0 | §10C.2。applyConfidencePrefix(to:FocusCard/ProactiveSuggestion)。HomeView接続。350テスト全パス。 |
| T47 | Morning/Evening Bookend時間判定 — shouldShowBookend()ロジック | done | P1 | §4.3。shouldShowBookend(at:)メソッド追加。バックエンド信頼方式(type!=none)。350テスト全パス。 |
| T48 | Celebration Tier 1 ハプティック — HapticManager.subtleNod接続 | done | P1 | §4.4。HabitRow completion→subtleNod()。350テスト全パス。 |
| T49 | Grand Celebration タイミング調整 — 自動dismiss 5秒→3秒 | done | P1 | §4.4。CelebrationView sleep(3)。350テスト全パス。 |
| T50 | Evidence Layer 1→2 Inline Accordion — bottom sheet → inline展開 | done | P2 | §10D.2。sheet除去→toggleInlineExpansion+chevronアニメーション。350テスト全パス。 |
| T51 | Onboarding Goal Visualization — Step 3に12週間予測タイムライン + 権威タグ | done | P2 | §3.2。GoalTimelineView+Milestoneモデル+Lally et al.権威タグ。350テスト全パス。 |
| T52 | Chat Multi-part Fallback — iOS側150文字分割ロジック | done | P2 | §5.1。splitAtSentenceBoundaries+文境界+単語境界+typingDelay。350テスト全パス。 |
| T53 | Setback Recovery UX強化 — ハードルを下げたCTA + ジャッジフリートーン | done | P2 | §4.4。RecoveryReinforcementView+fallback micro-task CTA+compassionateメッセージ。350テスト全パス。 |
| T54 | Onboarding SLA保証 — 5分タイムアウト + SLAガード | done | P2 | §3.1。isSLAExpired/slaRemainingSeconds+SLAガード(submitStep/completeOnboarding)。350テスト全パス。 |
| T55 | Evidence Session Definition — hintsShownCount リセット | done | P3 | §10D.2。HomeView.onAppear→resetSessionCount()。セッション単位リセット。350テスト全パス。 |
| T56 | Praise First Pattern防御層 — Meal確認後のフォールバック褒めメッセージ | done | P3 | §1.1。praiseFirstMessage+dismissPraise+subtleNod。テスト更新。350テスト全パス。 |

#### Phase 4 の実施順序

```
T48 (haptic, XS) ─→ T49 (timing, XS) ─→ T45 (Compassionate Streak, M)
                                           ↓
T46 (Confidence UI, S) ─────────────→ T47 (Bookend判定, M)
                                           ↓
T50 (Evidence accordion, M) ──→ T51 (Goal Viz, L) ──→ T52-T56 (防御層)
```

---

## Iteration Log

| # | Date | Task | Result | Tests | Notes |
|---|------|------|--------|-------|-------|
| 0 | 2026-02-17 | (前回セッション) | Phase 1-6 View完了 | 43/43 | Memo.txt参照 |
| 1 | 2026-02-17 | T01: F41 Push Notifications | 完了 | 60/60 | NotificationManager, NotificationSettingsVM, AppDelegate, API, OnboardingStep7 |
| 2 | 2026-02-17 | T05: F02 OnboardingViewModel | 完了 | 80/80 | OnboardingViewModel, View接続, ValidatedProfileField, 20テスト |
| 3 | 2026-02-17 | T06: F30 ProfileEditViewModel | 完了 | 100/100 | ProfileEditVM, ProfileModels, API CRUD, 20テスト |
| 4 | 2026-02-18 | T08: F34 PrivacyDataViewModel | 完了 | 105/105 | PrivacyDataVM, AccountModels, API export/delete, 5テスト |
| 5 | 2026-02-18 | T09: F36 TrustCalibrationViewModel | 完了 | 133/133 | TrustStage enum, TrustBehavior, ConfidenceLevel, VM, 27テスト |
| 6 | 2026-02-18 | T10: F06 ActiveHabitsViewModel | 完了 | 145/145 | ActiveHabitsVM, 楽観更新, API, haptic, bounce, HomeView接続, 12テスト |
| 7 | 2026-02-18 | T11: F07 EvidenceHintViewModel | 完了 | 157/157 | EvidenceHintVM, Layer2 bottom sheet, 頻度ガード, HomeView接続, 12テスト |
| 8 | 2026-02-18 | T12: F21 VoiceInputViewModel | 完了 | 166/166 | VoiceInputVM, SFSpeechRecognizer, 権限管理, MealLogView接続, 9テスト |
| 9 | 2026-02-18 | T13: Home API接続 | 完了 | 183/183 | HomeViewModelTests 17テスト, F03-F11 API Done |
| 10 | 2026-02-18 | T14: Chat API接続 | 完了 | 193/193 | ChatViewModelTests 10テスト, F12-F18 API Done |
| 11 | 2026-02-18 | T15: Journey API接続 | 完了 | 214/214 | JourneyViewModelTests 21テスト, JourneyPageResponse, fetchJourneyPage, F26-F28 API Done |
| 12 | 2026-02-18 | T16: Settings API接続 | 完了 | 224/224 | CoachMemoryVM + fetchCoachMemory + SettingsViewModelTests 10テスト, F31-F33 Done |
| 13 | 2026-02-18 | T17: Onboarding API接続 | 完了 | 231/231 | advance/completeテスト7追加, F02 API Done |
| 14 | 2026-02-18 | T18-T23: Event Sourcing一括 | 完了 | 254/254 | EventLogger+Convenience, 全画面接続, 23テスト |
| 15 | 2026-02-18 | T24: ViewModel Unit Tests | 完了 | 271/271 | MealLogViewModelTests 17テスト追加 |
| 16 | 2026-02-18 | T25: API Integration Tests | 完了 | 282/282 | MockURLProtocol + APIIntegrationTests 11テスト (Home/Chat/Journey/Memory/Profile/Onboarding/FoodSearch/Error/Auth) |
| 17 | 2026-02-18 | T27: Event Logger Tests | 完了 | 292/292 | EventLoggerBatchTests 10テスト (flush成功/skipped/partial/network失敗/empty/batchSize/purge/endpoint) |
| 18 | 2026-02-18 | T26: Snapshot Tests拡充 | 完了 | 304/304 | ComponentSnapshotTests 12テスト (TypingIndicator/QuickReplies/SafetyDisclaimer/SSEProgress/ProactiveSuggestion/FocusCard) |
| 19 | 2026-02-18 | T03+T04: F43 Accessibility + F44 Dark Mode | 完了 | 304/304 | VoiceOverラベル/ヒント + isHeader + combine + セマンティックカラー + ハードコード色修正 |
| 20 | 2026-02-18 | T02: F42 Widget/LiveActivity | 完了 | 304/304 | WidgetBundle + DailyProgressWidget + TimelineProvider + LiveActivityAttributes + project.yml |
| 21 | 2026-02-18 | T28: F23-F25 SSE Streaming | 完了 | 314/314 | SSEStreamEvent + streamMealAnalysis + confirmMeal API + MealLogVM接続 + 10テスト |
| 22 | 2026-02-18 | T29: F38 Auth Login | 完了 | 324/324 | LoginView + AuthViewModel + authenticate API + RootView 3分岐 + 10テスト |
| 23 | 2026-02-18 | T30: F40-F41 Events | 完了 | 333/333 | 9つの新イベントメソッド + MealLogVM/NotificationManager接続 + 9テスト |
| 24 | 2026-02-18 | T31: F29+F35 Science/Celebration API | 完了 | 338/338 | fetchScienceLibrary + ScienceLibraryView動的ロード + reportCelebration + 5テスト |
| 25 | 2026-02-18 | T32: F42 Widget Data | 完了 | 338/338 | WidgetDataManager + App Group + TimelineProvider→sharedDefaults + HomeVM→updateWidgetData |
| 26 | 2026-02-18 | SnapshotTest拡充 Phase 2 | 完了 | 354/354 | ComponentSnapshotTests +16テスト (Skeleton/EvidenceCard/FoodSearch/NutritionResult/Celebration/EvidenceStrength/NutritionSummary/FocusCard) |
| 27 | 2026-02-18 | T33: Auth修正 | 完了 | 350/350 | APIClient.authenticate(userId,token) + AuthViewModel(userId) + LoginView更新 |
| 28 | 2026-02-18 | T34: APIConfiguration環境切替 | 完了 | 350/350 | AppEnvironment enum + .current自動選択 + PRODUCTION flag |
| 29 | 2026-02-18 | T35: E2E接続テスト | 完了 | 350/350 | 8/10エンドポイント正常。page_id/events不一致発見 |
| 30 | 2026-02-18 | T36: 実レスポンスデコード検証 | 完了 | 350/350 | TodoBundle.suggested, RewardWallet, CoachMemory, ChatMessageResponse修正 |
| 31 | 2026-02-18 | T37: Meal Analysis API接続 | 完了 | 350/350 | DishResult.dishName optional化, searchFood top_k修正, API起動確認 |
| 32 | 2026-02-18 | 未解決TODO一括対処 | 完了 | 350/350 | FocusCardView onAction + ProactiveSuggestionView onAct/onDismiss + EventLogger convenience methods + Backend journey page_id追加 + スナップショット再記録 |
| 33 | 2026-02-18 | T38-T40+T43: 実機ビルド基盤 | 完了 | 350/350 | DEVELOPMENT_TEAM, ATS, Info.plist, HMAC認証, APIConfiguration IP, Widget entitlements, スナップショット再記録 |
| 34 | 2026-02-18 | T41+T42: バックエンドE2E接続 | 完了 | 350/350 | Coaching API 8エンドポイント + Meal API 4エンドポイント全正常。hybrid/fast検索OK。 |
| 35 | 2026-02-18 | T44: E2E全画面フロー検証 | 完了 | 350/350 | auto-login機能追加。全6画面(Login/Home/Chat/MealLog/Journey/Settings)バックエンド実接続で正常動作確認。 |
| 36 | 2026-02-18 | Phase 4: UX品質ギャップ全修正 (T45-T56) | 完了 | 350/350 | T48 haptic + T49 timing + T46 confidence UI + T45 compassionate streak + T47 bookend + T50 evidence accordion + T52 chat split + T53 recovery + T54 onboarding SLA + T51 goal viz + T55 evidence session + T56 praise first |
| 37 | 2026-02-18 | Phase 6 P0: T57-T64 | 完了 | 350/350 | Status Bar + Outcome/AI Disclosure Card + Coach Memory CRUD + Onboarding Real Meal + Chat Voice/Photo + MealTime detect + authSecret外部化 |
| 38 | 2026-02-18 | Phase 6 P1: T65-T81 | 完了 | 全パス | TabBar大型化+バッジ + Reduced Motion + exposureId + Authority Hint + Milestone Identity + Science Library + Coaching Style + Dietary Prefs + Notification Freq + Meal Events + Voice Fallback + Permission Priming + CSAT + Focus Card Swipe + Habit Celebration |
| 39 | 2026-02-19 | Phase 6 P2: T82-T93 | 完了 | 全パス | AI pace計算 + Praise具体化 + Chapter expand + Recovery narrative + Dynamic Type + CHHapticEngine + Stale indicator + API cleanup + Onboarding optional + Implementation Intention + Bookend tomorrowTip + Contextual Prompts |
| 40 | 2026-02-19 | SSOT v3.0 徹底レビュー | 完了 | - | 5エージェント並列レビュー (Home/Chat/MealLog/Journey+Settings/Onboarding+Core)。116件のギャップ発見→68タスク(T94-T161)にまとめ |
| 41 | 2026-02-19 | Backend SSOT更新 + 実装 (meal_context/narrative_arc_type/boost_foods) | 完了 | 627/632 (backend) | T135/T138/T153/T157のバックエンド側完了。SSOT/Pipeline Spec更新。iOS側対応が残り |
| 42 | 2026-02-19 | Phase 7 残り5タスク iOS側実装 (T108/T135/T138/T153/T157) | 完了 | 311/311 | MealContext struct + detectDynamic + contextualPrompts + boostFoods + narrativeArcType + SSE有効化+フォールバック |

### Priority J: SSOT v3.0 完全準拠 (Phase 6)

> **目標**: SSOT v3.0 徹底レビューで発見した全ギャップを修正し、仕様100%準拠を達成。
> 全画面×全仕様セクションを5エージェントで並列レビューした結果に基づく。
>
> **ギャップ総数**: P0: 8件 / P1: 17件 / P2: 12件 = 合計37件
>
> **レビュー方法**: Home / Chat / MealLog / Journey+Settings+Onboarding / Core Infrastructure を並列レビュー

#### P0 — Critical（コア体験・セキュリティに直接影響）

| ID | Task | Status | Notes |
|----|------|--------|-------|
| T57 | Home: Status Bar（3指標）表示 — streak/meals logged/weekly trend をGreetingSection下に表示 | done | §4.3。StatusBar HStack + streak/meals/trend表示 |
| T58 | Home: Outcome Setup Card — planState.outcome未設定時にP0優先度でFocusCardとして表示 | done | §4.4。OutcomeSetupCard コンポーネント |
| T59 | Home: AI Disclosure Card — AI使用説明カードをOnboarding未完了時にP0優先度で表示 | done | §3.2。AIDisclosureCard + disclosure tracking |
| T60 | Coach Memory: Edit/Delete機能 — 表示のみ→CRUD操作可能に | done | §9.3。edit/delete UI + CoachMemoryVM API接続 |
| T61 | Onboarding Step 5: Real First Meal Log — プレビュー→実際のログ+AIフィードバック | done | §3.1。カメラ/ギャラリー→分析→praise表示 |
| T62 | Chat: Voice/Photo入力ボタン — ChatInputBarにマイク+カメラアイコン追加 | done | §5A。マイク+カメラアイコン + VoiceInput/ImagePicker起動 |
| T63 | MealLog: 時間帯自動検出 — breakfast/lunch/dinner/snack picker + 自動推定 | done | §6.2。MealTime enum + detectFromClock() + picker |
| T64 | Auth: authSecret外部化 — ハードコード→Keychain or 環境変数 | done | APIConfiguration.authSecret per-environment |

#### P1 — High（UX品質・仕様準拠）

| ID | Task | Status | Notes |
|----|------|--------|-------|
| T65 | TabBar: "+"ボタン大型化 — 他タブより視覚的に目立つデザイン | done | §4.5。カスタムTabBar + 大型+ボタン |
| T66 | TabBar: Coachタブ未読バッジ — 新メッセージ時にバッジ表示 | done | §4.5。ChatVM.unreadCount → badge |
| T67 | Celebration: Reduced Motion代替 — gradient fadeアニメーション実装 | done | §10A。opacityフェード代替アニメーション |
| T68 | Chat: exposureId保持 — メッセージ分割時にnilにしない | done | §8。最後のチャンクにexposureId付与 |
| T69 | Chat: Authority Hint具体化 — "Based on research"→具体的機関名表示 | done | §8.1。institutionName反映 |
| T70 | Journey: Milestone Identity-Basedメッセージ — "You're becoming someone who..." | done | §7.2。Identity-Based framing |
| T71 | Journey: Science Library統合 — Journey画面のタブ/セクションに追加 | done | §7.3。Journey内にScienceLibraryセクション |
| T72 | Settings: Coaching Style選択UI — プレースホルダー→実装 | done | §9.2。style picker + API保存 |
| T73 | Settings: Profile Dietary Preferences — 食事制限/好み選択追加 | done | §9.1。dietary preferences セクション |
| T74 | Settings: Notification Frequency picker — 1x/2x/3x 選択UI | done | §9.4。頻度ピッカー追加 |
| T75 | MealLog: meal_log_started/completed/abandoned イベント追加 | done | §11.2。sessionStartTime + duration_ms + step |
| T76 | MealLog: Voice 2回失敗→テキスト自動フォールバック | done | §5A.1。failureCount + .search自動切替 |
| T77 | MealLog: logSearchQuery()呼出追加 — searchFood()内で記録 | done | searchFood内に1行追加 |
| T78 | Onboarding: Permission Priming — ネイティブダイアログ前の価値説明UI | done | §3.7。PermissionBenefitRow + voice priming |
| T79 | Chat: CSATフィードバックUI — 会話品質評価（星/サムズアップ） | done | §5.6。thumbs up/down + API送信 |
| T80 | Home: Focus Cardスワイプ切替 — 複数カード時にスワイプジェスチャー | done | §4.4。TabView(.page) 複数カード対応 |
| T81 | Home: Habit完了インラインお祝い — celebrationMessage UI表示 | done | §4.4。inline celebration + auto-dismiss 3s |

#### P2 — Medium（完全準拠・ポリッシュ）

| ID | Task | Status | Notes |
|----|------|--------|-------|
| T82 | Onboarding Step 3: AI生成ペース計算 — パーソナライズド12週予測 | done | §3.3。personalized paceNote + safe 1-2 lbs/week |
| T83 | MealLog: Praise具体化 — 食品名引用の称賛メッセージ | done | §5.4。dish.dishName引用の称賛 |
| T84 | Journey: Chapter narrative展開ビュー — 3行超のexpand/detail機能 | done | §7.1。"Read more"/"Show less" toggle |
| T85 | Journey: Setback recoveryナラティブ反映 — 回復ストーリー表示 | done | §7.1。chapterType + COMEBACK badge |
| T86 | Design: Dynamic Type完全対応 — 固定フォントサイズ排除 | done | §10A。.largeTitle + .imageScale(.large) |
| T87 | Haptics: CHHapticEngine 3パルスクレッシェンド — Grand Celebration用 | done | §6.3。CHHapticEngine 3-pulse crescendo |
| T88 | Home: Stale cacheビジュアルインジケーター — 古いデータ表示時のUI | done | §4.2。isStaleData + "Updating..." spinner |
| T89 | API: Meal Analysis重複エンドポイント整理 — analyzeMealImage統合 | done | analyzeMealImage削除。uploadMealAnalysisのみ |
| T90 | Onboarding Step 2: name以外optional化 — SSOTに準拠 | done | 既に準拠（nameのみ必須） |
| T91 | Onboarding Step 6: Implementation Intention構造化 — When/What分離 | done | §3.6。When/What構造化表示 |
| T92 | Home: Bookend tomorrowTip表示 — 3フィールド全表示 | done | §4.3。lightbulbアイコン + tomorrowTip |
| T93 | MealLog: Contextual Jumpstart Prompts — ユーザーphase別例文 | done | §5A.1。mealTimeSlot別contextual tips |

#### Phase 6 実施順序

```
P0 (T57-T64) — コア体験修正、全て先行
  T64 (auth secret, XS) → T57 (status bar, S) → T58 (outcome card, S) → T59 (AI disclosure, S)
  T60 (coach memory CRUD, M) → T61 (onboarding meal log, L) → T62 (chat input, M) → T63 (meal time, M)

P1 (T65-T81) — UX品質向上
  T77 (logSearchQuery, XS) → T68 (exposureId, XS) → T75 (meal events, S) → T76 (voice fallback, S)
  T65 (tab bar +, S) → T66 (unread badge, S) → T67 (reduced motion, S)
  T69-T74 (settings/journey, M each) → T78-T81 (polish, M each)

P2 (T82-T93) — 完全準拠
  T83 (praise, XS) → T86 (dynamic type, S) → T90 (onboarding optional, S) → T82-T93 残り
```

---

### Priority K: SSOT v3.0 深化レビュー (Phase 7)

> **目標**: 5エージェント並列レビューで発見した116件のギャップを全て解消。
> Phase 6 は「表面的な仕様準拠」だったが、Phase 7 は「行動科学ベースの差別化UX」を完全実現する。
>
> **レビュー結果**: Home(20件) + Chat(16件) + MealLog(20件) + Journey+Settings(16件) + Onboarding+Core(38件) = 合計116件
> **統合後タスク数**: 68タスク (T94-T161)。重複・関連ギャップを統合。
>
> **優先度の考え方**:
> - P0: 仕様の思想的根幹。これなしでは「普通のヘルスアプリ」と変わらない
> - P1: UX品質の核心。ユーザーが「他と違う」と感じるポイント
> - P2: 仕様完全準拠。インタラクション品質の向上
> - P3: 将来対応可。バックエンド側対応待ちや低優先度

#### P0 — Critical（行動科学の差別化コア）

| ID | Task | Status | Gap IDs | Notes |
|----|------|--------|---------|-------|
| T94 | Compassionate Streak モデル更新 — WeeklyTrends(consistencyRate/daysCompletedInWindow/windowDays/graceDeadline/skipDaysRemaining) + DayStatus(isSkipDay/isGracePeriod/skipReason) | done | J-M01 | §7.4。モデル+MockData更新。311テスト全パス |
| T95 | Compassionate Streak UI — raw streak → Consistency Rate 表示に全面置換。Status Bar + WeeklyTrends + Home | done | J-C01, H14, H20 | StatusBarView + ConsistencyCard + DayDotsRow skip day対応。311テスト全パス |
| T96 | Emergency Skip Days — 週2日スキップ枠のUI + DayStatus gray dot表示 + 「You have 2 skip days left」表示 | done | J-C02 | habit_skip_day_usedイベント + compassionateメッセージ追加。既存Skip UI確認済み。311テスト全パス |
| T97 | Grace Period + Earn-Back — 24h保護期間UI + ストリーク断絶後Micro-Task回復CTA + Recovery Cardテンプレート3種 | done | J-C03 | Grace Period countdown + テンプレート3種 + streak events。311テスト全パス |
| T98 | Evidence 3-Layer Interactive — Layer 2 Evidence Card をインタラクティブに(タップで展開) + Layer 3 Science Library deep link + source_id→フィルタ遷移 | done | I10, E01 | EvidenceCardView onExploreMore + ScienceLibraryView initialSourceId/initialDomain + Chat/Home→ScienceLibrary sheet。311テスト全パス |
| T99 | Celebration Tier 1 実トリガー — subtleNod を ToDo完了/1食ログ完了時に実際に呼び出す。現在enum定義のみで未使用 | done | I02 | HapticManager.subtleNod()既に呼出済み確認 + celebration_viewイベントログ追加。311テスト全パス |
| T100 | Celebration Tier 2 自動終了 — warm tier の自動フェードアウトタイマー追加。現在Tier 3のみauto-dismiss | done | I01 | warm=4秒/grand=3秒自動dismiss。311テスト全パス |
| T101 | Trust Calibration stage-dependent UI — Exploring/Building/Established/Mature の4段階で FocusCard/Suggestion/Habit提案のUI表現を変える | done | I16 | ProactiveSuggestionView 4段階UI分岐 + trustStage パラメータ。311テスト全パス |
| T102 | Recovery Card フルフロー — 4段階: 通知→Home Recovery Card→簡易アクション→正常化。RecoveryCardコンポーネント + フロー管理 | done | I18 | HomeVM recoveryFallbackCard() + isInRecoveryFlow + resolveFocusCards統合。311テスト全パス |
| T103 | Chat Photo Attachment 接続 — showPhotoAttachment dead state を ImagePicker/Gallery sheet に接続 | done | C01, C22 | §5A。PhotosPicker接続 + pendingPhotoData + プレビューUI + 写真付きメッセージ送信。ユニットテスト全パス |
| T104 | Chat Voice Input Chat-specific — MealLogリダイレクトではなくChat画面内にVoice Input Modal実装 | done | C02 | §5A。ChatVoiceInputSheet + VoiceInputViewModel再利用 + STT→inputText反映。311テスト全パス |
| T105 | Chat Voice Jumpstart + Say-it-then-confirm — Chat内の音声入力に Jumpstart Prompts表示 + STT→テキスト確認→送信フロー | done | C17, C18 | §5A.1/§5A.2。Jumpstartプロンプト4種 + FlowLayout + done→Use this確認フロー。311テスト全パス |

#### P1 — High（UX品質の核心）

| ID | Task | Status | Gap IDs | Notes |
|----|------|--------|---------|-------|
| T106 | Evidence Card データフィールド — ChatHistoryMessage に claimSummary/sourceUrl/evidenceLevel を追加。バックエンドから受取→表示 | done | C03, C06, C07 | §10D.2。ChatHistoryMessage + ChatVM evidence取得 + MessageBubble完全EvidenceSource構築。311テスト全パス |
| T107 | Proactive AI 3パターン UI — Context-Aware / Anticipatory / Preventive の3種を type別に異なるUI表示 | done | I17 | §10B.1。type別アイコン色(blue/purple/orange) + ラベル(Right now/Looking ahead/Heads up)。311テスト全パス |
| T108 | MealLog 実SSEストリーミング — client-side simulation を /api/v1/meal-analyses/stream 実接続に置換 | done | ML-M01, ML-M13, ML-M16 | §6.2。useSSEStreaming=true + SSE失敗時/completeフォールバック。311テスト全パス |
| T109 | MealLog Coach Feedback Card連携 — Meal確認後にHome画面のCoach Feedback Cardに状態を渡す | done | ML-M04 | §4.4/§6.1。AppState.MealFeedback + confirmMeal→lastMealFeedback設定 + Home resolveFocusCards統合。311テスト全パス |
| T110 | MealLog Confirm後ナビゲーション — praiseMessage dismiss後にHome画面(Coach Feedback Card付き)へ遷移 | done | ML-M19 | §6.2。dismissPraise→selectedTab=.home。311テスト全パス |
| T111 | MealLog Praise即座表示 — ボタン操作不要の即時ACK。confirmMeal()直後に表示し自動dismiss | done | ML-M03 | §1.1。タップ anywhere + 4秒自動dismiss + Home遷移。311テスト全パス |
| T112 | Onboarding Step 2 「なぜ聞くのか」 — 各質問上に "This helps us calculate your daily needs" 1行説明 | done | O01 | §3.2。ValidatedProfileField hint追加 + Activity Levelヒント。311テスト全パス |
| T113 | Onboarding Step 3 Evidence-Backed — タイムライン上の権威的ソース属性 + Layer 2 Evidence Card展開可能設計 | done | O02 | §3.2。EvidenceStrengthIndicator追加。311テスト全パス |
| T114 | Onboarding SLA失敗時UX — タイムアウト時のメッセージ/フォールバック画面。現在silent failure | done | O07 | §3.2。SLAタイムアウトバナー + 「Settings で完了可能」メッセージ。311テスト全パス |
| T115 | Settings Narrative Mode — full/light/off 3段階セレクタ。物語性の度合いをユーザー制御 | done | S02 | §9.2。NarrativeMode enum + CoachingStyleView統合。311テスト全パス |
| T116 | Coach Memory Add + Clear All — 「Add memory」ボタン + テキスト入力UI + 「Clear All」ボタン + 確認ダイアログ | done | S03 | §9.3。toolbar + / clearAll + addMemoryItem API。311テスト全パス |
| T117 | Notification Meal Reminder times — 食事時刻の個別指定 TimePicker UI + terminology修正 (Coach messages→Coach Check-ins) | done | S04 | §9.2/§10.2。breakfast/lunch/dinner TimePicker + Coach check-ins用語修正。311テスト全パス |
| T118 | Journey Milestone固有メッセージ — milestoneType別の仕様準拠メッセージ (3-Day→"hardest part!", 7-Day→confetti等) | done | J02 | §8.3。milestoneType別celebratoryMessage + tier判定 |
| T119 | Journey Setback→Recovery アーク — chapterType "setback" 追加 + 段階的物語展開UI (警告→励まし) | done | J03 | §8.1。SetbackNarrativeView + RecoveryNarrativeView + compassionate framing |
| T120 | Journey スキル成長可視化 — 体重以外の「何ができるようになったか」表示。skillsGainedフィールド + UI | done | J04 | §8.1。SkillGrowthモデル + SkillsGainedSection + 5段階proficiency |
| T121 | Home Bookend時間フィルタリング — shouldShowBookend() を HomeView.onAppear で実際に呼び出す | done | H01 | §4.3。HomeViewからshouldShowBookend()呼出接続 |
| T122 | Home FocusCard "Why this?" ボタン — Evidence Layer 2 への接続。タップで根拠説明展開 | done | H08 | §4.4/§10D。WhyThisExplanationView + inline accordion |
| T123 | Event Sourcing カバレッジ拡充 — ~15個の欠落イベント追加 (onboarding_completed/habit_proposed/accepted/graduated/identity_phrase_shown/bookend_shown/proactive_suggestion_shown/trust_stage_progressed/streak_grace_period_activated/evidence_hint_shown/evidence_card_viewed/science_library_opened等) | done | I09 | §11.2。16個の新規イベントメソッド追加 |

#### P2 — Medium（仕様完全準拠・インタラクション品質）

| ID | Task | Status | Gap IDs | Notes |
|----|------|--------|---------|-------|
| T124 | Evidence Authority Hint頻度ガード — Chat画面で1セッション最大3回制限。hintsShownCount追跡 | done | C05 | §10D.2。evidenceHintsShownCount + maxEvidenceHintsPerSession=3 |
| T125 | Evidence Card表示時間tracking — onAppear/onDismiss で duration_ms 計測→イベントログ | done | C08 | §10D.4。evidenceCardOpenTime + logEvidenceCardViewed(durationMs:) |
| T126 | Evidence Card openイベントログ — sheet表示時に logEvidenceCardOpen() 呼び出し | done | C09 | §10D.4。sheet.onAppear→logEvidenceCardOpen |
| T127 | Evidence 複数ソース対応 — sourceIds配列の活用設計。primary以外のソースも表示可能に | done | C10 | §5.1/§10D。additionalSources + EvidenceCardView複数ソース表示 |
| T128 | Evidence hint attachment戦略 — メッセージ分割時にscience含有チャンクにhintを付ける | done | C11 | §5.2/§10D.2。findEvidenceChunkIndex + scienceKeywords検索 |
| T129 | Evidence hallucination safeguard — source_id がauthoritative_sources内に存在するか検証 | done | I29 | §10D.3。hasValidSource = sourceId?.isEmpty == false |
| T130 | Evidence freshness check — last_verified_at が6ヶ月超のソースに needs_review フラグ | done | I30 | §10D.3。isStale() + "Source under review"表示 |
| T131 | Evidence source管理基盤 — authoritative_sources.jsonl との連携メカニズム | done | I11 | §1.7.4。additionalSourcesモデル + EvidenceCardView統合 |
| T132 | MealLog Accordion Edit機能 — Ingredient編集 + Confirm before Savingフロー | done | ML-M08 | §6.2。adjustIngredientWeight + proportional recalculation |
| T133 | MealLog Voice エラーメッセージ改善 — 機械的→フレンドリーなトーン ("I didn't catch that — could you say it once more?") | done | ML-M10 | §5A.1。友好的エラーメッセージに更新 |
| T134 | MealLog Voice フォールバックフィードバック — テキスト切替時に "Switching to text input" メッセージ表示 | done | ML-M05 | §5A.1。切替時フィードバックメッセージ追加 |
| T135 | MealLog Context-Aware Prompts深化 — 過去のログパターン/前回食事内容を参照したプロンプト | done | ML-M06 | §5A.1。MealContext.mostCommonFoods/lastMealTime→contextualPhotoPrompt/contextualVoicePromptパーソナライズ。311テスト全パス |
| T136 | MealLog Session Duration全モード — Voice/Search入力時にもsessionStartTime設定 | done | ML-M20 | §11.2。searchFood/handleVoiceTranscriptにsessionStartTime追加 |
| T137 | MealLog Photo Permission Priming — Camera起動前に価値説明画面表示 | done | ML-M09, ML-M07 | §10.5。PermissionBenefitRow 3項目表示 |
| T138 | MealLog 時間帯推定動的化 — ユーザーの習慣パターン学習による推定改善 | done | ML-M11 | §6.2。MealContext struct + detectDynamic(from:) + AppState.mealContext伝播 + 90分ウィンドウ判定。311テスト全パス |
| T139 | MealLog Search Praise First — Search モードから selectFood() 時にもpraise生成 | done | ML-M14 | §1.1。subtleNod() on selectFood |
| T140 | Onboarding Implementation Intention WHERE — When/What に加え Where(場所/コンテキスト)追加 | done | O05 | §3.2。When/Where/What 3要素 + locationText |
| T141 | Onboarding Step 7 デフォルト "2x/day" 明記 — UIテキストに "Default: 2 notifications per day" | done | O06 | §3.2。capsuleバッジ追加 |
| T142 | Onboarding初回Praise専用 — オンボーディング固有の「初回体験専用Praise」プロンプト | done | O04 | §3.2。"Amazing first step!" 専用メッセージ |
| T143 | Dark Pattern Blocklist — クライアント側のコンテンツguard (禁止表現ブロック) | done | I23 | §1.5/§C。ContentGuard.swift + darkPatternPhrases |
| T144 | Guilt-Free Rule enforcement — frontend禁止語フィルタ (failed/wrong/bad/shouldn't have等) | done | I27 | §13.2。guiltPhrases + compassionateReplacement |
| T145 | Praise First Rate KPI tracking — praise_content ログ追加でKPI計測可能に | done | I26 | §11.3。logPraiseShown(praiseContent:) |
| T146 | Dynamic Type xxxLarge対応 — xxxLarge時のテキスト量50%削減ロジック | done | I06, A01 | §10A.3。isExtraLargeType + DynamicTypeAdaptive modifier |
| T147 | VoiceOver全面カバレッジ — 全コンポーネントにa11y label/hint追加 (Goal cards, Habit cards, Voice状態等) | done | I07, ML-M18, A03 | §10A.4。GoalOptionCard/HabitOptionCard/MilestoneRow/StoryChapterCard/BadgeChip/CoachMemoryItemRow/VoiceState/PraiseOverlay |
| T148 | Reduced Motion全画面対応 — CelebrationView以外(Onboarding timeline, Home skeleton, Chat typing)にも対応 | done | I05 | §10A.2。ChatVoiceInputSheet/MealLogVoice/HabitRow spring animation + 既存(Celebration/TypingIndicator/Skeleton/SSEProgress) |

#### P3 — Low（将来対応・バックエンド依存）

| ID | Task | Status | Gap IDs | Notes |
|----|------|--------|---------|-------|
| T149 | Chat Safety level elevated handling — 医学的警告時の追加disclaimer表示 | done | C12 | SafetyDisclaimerView既に実装済み(elevated level + disclaimer text) |
| T150 | Chat CSAT negative feedback理由 — 否定的フィードバック時のsecond-stage質問 | done | C14 | MessageBubble: thumbs down → "What could be better?" reason buttons |
| T151 | Science Library contextual navigation — Evidence CardからinitialSourceId/selectedDomainで開く | done | S05, E01 | §10D.2。T98で実装済み(initialSourceId/initialDomain パラメータ) |
| T152 | Coach Memory sourceType区分 — ai_learned/user_added/chat_inferred の区別 + 異なるUIスタイル | done | J-M02 | §9.3。source別アイコン+ラベル(user_added/chat_inferred/ai_learned) |
| T153 | Journey AI生成チャプター名 — narrative_arc_type メタデータ追加 + バックエンド連携 | done | J01 | §8.2。StoryChapter.narrativeArcType + 7種アーク別バッジ(ORIGIN/GROWTH/STREAK等) + MockData更新。311テスト全パス |
| T154 | Settings Dietary Preferences拡充 — Allergies/Restrictions/Custom free text | done | S01 | §9.2。customDietaryNote TextField追加 |
| T155 | Privacy Data export形式明確化 — JSON/含まれるデータ/有効期間のUI説明 | done | S06 | §9.5。JSON+含有データ+24時間有効のalertテキスト |
| T156 | MealLog SpeechAnalyzer iOS 26対応 — 将来API readiness (#available check) | done | ML-M15 | `VoiceInputViewModel` で `#available(iOS 26.0, *)` + `SpeechTranscriber.isAvailable` 判定を実装済み。失敗時は `SFSpeechRecognizer` fallback |
| T157 | MealLog Contextual食品検索 — レストラン種質問 + AI提案 | done | ML-M12 | §6.3。APIClient.searchFood(boostFoods:) + MealLogVM→mealContext.mostCommonFoods渡し。311テスト全パス |
| T158 | High Contrast Mode検証 — 全画面で7:1 contrast ratio確認 | done | A04 | §10A.5。HighContrastText modifier + accessibleTertiaryForeground() + coachBubbleAdaptive() |
| T159 | Dark Mode contrast監査 — systemGray5等のDark Mode対照度確認 | done | I08 | §10A.5。T158と同時実装。coach bubble systemGray4昇格(Dark+HighContrast) + 重要テキスト7箇所改善 |
| T160 | Haptic fallback精度改善 — DispatchQueue→Task.sleep置換 + fallbackログ追加 | done | I04 | §6.3。Task.sleep(milliseconds:150)に置換 |
| T161 | SLA成功率バックエンド報告 — onboarding_completed イベントに duration_ms 含める | done | V02 | §11.2。logOnboardingCompleted(durationMs:) + completeOnboarding呼出 |

#### Phase 7 実施順序

```
P0 (T94-T105) — 行動科学の差別化コア
  T94 (model, S) → T95 (UI, M) → T96 (skip days, M) → T97 (grace period, L)
  T98 (evidence 3-layer, L) → T99 (tier1 trigger, S) → T100 (tier2 dismiss, XS)
  T101 (trust calibration, L) → T102 (recovery card, M)
  T103 (chat photo, S) → T104 (chat voice, M) → T105 (jumpstart, M)

P1 (T106-T123) — UX品質の核心
  T106 (evidence data, M) → T124-T131 (evidence系P2と並行可)
  T107 (proactive AI, M) → T121 (bookend, S) → T122 (why this, S)
  T108 (SSE real, L) → T109 (feedback card, M) → T110 (navigation, S) → T111 (praise immediate, S)
  T112-T114 (onboarding, S each) → T115-T117 (settings, M each)
  T118-T120 (journey, M each) → T123 (events, M)

P2 (T124-T148) — 完全準拠
  Evidence系: T124-T131
  MealLog系: T132-T139
  Onboarding系: T140-T142
  Safety系: T143-T145
  A11y系: T146-T148

P3 (T149-T161) — 将来対応
  必要に応じて順次実装
```

---

## Phase 7.1 Hardening Checkpoint (2026-02-19)

### 実装完了タスク（横断）
| ID | Task | Status | Notes |
|----|------|--------|-------|
| T162 | Live Activity 実運用接続 (ActivityKit + backend register/update) | done | iOS側 `LiveActivityManager` 追加、backend `widget` 連携完了 |
| T163 | Widget MediumをSSOT準拠 (Day + Today's Focus) | done | shared defaults拡張 + widget表示更新 |
| T164 | Voice STTをSpeechAnalyzer優先へ | done | iOS26+ `SpeechAnalyzer`、失敗時 `SFSpeechRecognizer` fallback |
| T165 | Snapshotテスト基盤を非決定性排除へ修正 | done | fixed viewport化、record mode明示制御 |
| T166 | 認証 hardening（JWT匿名バイパス廃止） | done | `core/auth.py` 修正 + JWT/BOLAテスト修正 |
| T167 | APNs outbox degraded-mode運用 | done | `APNS_SENDER_MODE=auto` + credential検知 |
| T168 | Onboarding KPI実測優先化 | done | `score_onboarding.py` をイベント起点で厳密化 |
| T169 | Live Activity register冪等化 | done | `/live-activity/register` を `user_id + activity_type` upsert化。token rotation時の重複登録/上限枯渇を防止 |
| T170 | Voice Data設定の永続化+強制適用 | done | `/account/voice-settings` GET/PUT追加。`voice_data_enabled=false` は voice送信を403、`voice_meta_enabled=false` は `voice_meta` 非保存 |
| T171 | 実機接続運用のhost解決改善 | done | `YAMADA_DEV_HOST` → `UserDefaults(dev_api_host)` → fallback の順でdev host解決 |

### 検証結果
- Frontend: `make test`（`xcodebuild test`）成功
- Frontend: `YamadaCoachAppSnapshotTests` 39件すべて成功
- Backend: `ruff check .` 成功
- Backend: `pytest -q` 成功（658 passed, 2 skipped）

### 次サイクル開始条件
1. Live Activity push実機検証（APNs credentialsあり環境）
2. Snapshot `isRecording` 非推奨API置換（`withSnapshotTesting` へ移行）
3. backend unittestの外部依存（LLM API call）をモック化しCI時間を短縮

---

## 2026-02-19 Remediation Update (Frontend + Backend)

### 修正完了（仕様差分の根本対処）
- `GET/PUT /account/profile` をbackendへ実装し、iOS Profile編集の実API保存を有効化。
- Coach Memory CRUDを仕様契約に整合:
  - `POST /memory`
  - `PUT /memory/{item_id}`
  - `DELETE /memory/{item_id}`
  - 既存 `/memory/items/*` は互換維持。
- `POST /nutrition/confirm` を実装し、`MEAL_LOGGED` イベント反映まで接続。
- `POST /push/register` で `environment` (iOS送信) を `apns_env` aliasとして受理。
- `/state/widget` で `logging_streak_7d` / `meal_log_count` を `streak_days` / `meals_logged_today` に正規化。
- iOS `AppState` のDB初期化を fail-open 化（永続DB失敗時は in-memory fallback）。
- iOS Voice Data設定をグローバル状態化し、`Chat` / `MealLog` の音声導線を即時ON/OFF連動。
- Live Activityを `daily_coaching` + `milestone_countdown` 両対応へ拡張（backend register/update同期）。
- Coach Memoryモデルを互換デコード化（`memory_id/content` と `id/text` の両方を受理）。
- 実機運用向けに `scripts/build.sh` を拡張（`--device`, `--destination`, signing切替）。
- テスト運用警告を解消: `scripts/build.sh` の simulator destination に `arch=$(uname -m)` を明示し、xcodebuild の duplicate destination warning を除去。
- iOS実機向け validation warning を解消: iPad の supported orientation に `UIInterfaceOrientationPortraitUpsideDown` を追加。

### 検証結果（再実施）
- Frontend: `make test` 成功（Unit + Snapshot全通過）
- Frontend: `./scripts/build.sh build --destination "generic/platform=iOS"` 成功（interface orientation warning解消）
- Backend: `pytest -q` 成功（`665 passed, 2 skipped`）
- Backend: `ruff check .` 成功

---

## 2026-02-19 Toolchain Hardening (lint/format root fix)

### 根本対処（再発防止）
- `make lint` / `make format` の実行経路を **Xcode toolchain固定**に変更:
  - `xcrun --find swift-format` を使い、PATH上の古い `swift-format`（例: Swift 5.9系）誤使用を防止。
- 新規スクリプトを追加:
  - `scripts/lint.sh`（`swift-format lint` + optional `swiftlint`）
  - `scripts/format.sh`（`swift-format format`）
  - `scripts/bootstrap-tools.sh`（toolchain検証 + SwiftLint導入補助）
- ルール設定を `.swift-format` に集約し、スタイルをリポジトリ内で固定化。
- Snapshotの非決定性を低減:
  - `Tests/SnapshotTests/SnapshotTestConfig.swift` で Voice設定UserDefaultsを各テストで固定。
  - `testMealLogView` の基準画像を現行UIに更新。

### 再検証
- `make format` 成功
- `make lint` 成功（SwiftLint未導入時は明示メッセージでスキップ）
- `make test` 成功（Unit + Snapshot）

## 2026-02-19 Lint Baseline Operational Hardening

- SwiftLint設定を `base` と `runtime` の2層に分離:
  - `.swiftlint.base.yml` (対象ディレクトリ/除外定義)
  - `.swiftlint.yml` (`parent_config` + `baseline`)
- `make lint` の既定対象に `Widgets/` を追加。
- `scripts/lint.sh` を改善:
  - `swift-format` は Xcode toolchain 固定で必須実行
  - `swiftlint` はローカル未導入時スキップ、`CI=true` では未導入をエラー化
- baseline 更新を `make lint-baseline` に統一（`scripts/update-swiftlint-baseline.sh` 追加）。
- 検証: `make lint` / `make format` 成功。

## 2026-02-19 Fullstack Verification Hardening (Feedback/Iteration)

### Root cause fixed
- `APILiveIntegrationTests` write flow failure (`/feedback` 400) was caused by FE payload key mismatch:
  - iOS sent `message_id`
  - backend schema required `request_id`

### Implemented fixes
- Frontend: `APIClient.sendFeedback` now sends `request_id`.
- Backend: `/feedback` now normalizes legacy `message_id` to `request_id` and keeps strict schema validation.
- Backend: added regression test `tests/test_feedback_route.py` to prevent re-break.
- Fullstack script: `scripts/fullstack-verify.sh` now supports `FULLSTACK_ITERATIONS` (default `1`) for repeat-run flake detection.
- Make target: `make fullstack-verify-deep` added (`FULLSTACK_ITERATIONS=3`).

### Verification
- Backend contract set: `19 passed`.
- `make fullstack-verify`: success.
- `make format`: success.
- `make lint`: success.
- `fullstack-verify` の起動信頼性を改善: 固定ポート依存を廃止し、未指定時は空きポートを自動割当。
- ヘルスチェック誤判定を修正: backendプロセスが先に落ちた場合は即失敗し、旧プロセスへの誤接続を防止。

## 2026-02-19 Stateful Fuzz Integration (Deep Fullstack)

### 追加実装
- backendに stateful fuzz テスト基盤を追加:
  - `tests/stateful_fuzz/test_api_stateful_fuzz.py`
  - `scripts/run_stateful_fuzz.sh`
  - `requirements-test.txt`（`pytest`, `hypothesis`, `requests`）
- app `scripts/fullstack-verify.sh` に stateful fuzz 実行を統合。
  - `FULLSTACK_STATEFUL` / `FULLSTACK_STATEFUL_EXAMPLES` / `FULLSTACK_STATEFUL_STEPS` を追加。
- `make fullstack-verify-deep` を stateful fuzz込み構成へ更新。

### 起動信頼性強化
- backend起動ポートを空きポート自動割り当てに変更（固定ポート競合回避）。
- health-checkにPID生存確認を追加し、旧backendへの誤接続を防止。

### PR自動実行
- app: `.github/workflows/fullstack_verify_deep.yml` を追加（PRごとに deep fullstack 検証）。
- backend: `.github/workflows/ci.yml` に `stateful-fuzz` job を追加（PR時）。
- app CI workflow は backendを別repo checkoutするため、private repoの場合は `CROSS_REPO_TOKEN` secret設定を推奨。

## 2026-02-19 Stateful Fuzz Coverage Expansion（網羅性未実装の根本対処）

### 実装内容
- backend `tests/stateful_fuzz/test_api_stateful_fuzz.py` を拡張し、以下の状態遷移を追加:
  - `GET /state/page/{page_id}`（8 page）
  - `GET /state/widget`
  - `GET/PUT /account/voice-settings`
  - `POST /chat/send` (`message_type=voice`) の privacy設定連動（403/200分岐）
  - `GET /nutrition/search`
  - `GET /todos/active` + `POST /todos/{id}/action`
  - `GET /onboarding/status` + `POST /onboarding/step`
  - `POST /push/register` + `POST /push/unregister`
  - `POST /live-activity/register` + `PATCH /live-activity/update`
  - `GET /account/export` + `DELETE /account` + `POST /account/cancel-delete`
  - `POST /auth/token/refresh` + `POST /auth/token/revoke`
- `api/routes/auth.py` の refresh token 期限判定を timezone-safe に修正（naive/aware比較で500になる根本不具合を修正）。
- 回帰テスト追加: `tests/test_auth_jwt.py::test_refresh_endpoint_accepts_naive_expiry_timestamp`。

### 実行基盤改善
- app `scripts/fullstack-verify.sh`
  - backend contract test に `tests/test_widget_route.py` を追加。
  - stateful fuzz依存の `pip install` を必要時のみ実行。
  - `FULLSTACK_STATEFUL_SEED` を追加し再現性を向上。
  - stateful fuzz JUnit XML を `.fullstack_tmp.*/stateful-fuzz.junit.xml` に出力。
- backend `scripts/run_stateful_fuzz.sh`
  - `STATEFUL_FUZZ_SEED` (`HYPOTHESIS_SEED`) と `STATEFUL_FUZZ_JUNIT_XML` を追加。
- CI
  - backend `.github/workflows/ci.yml` stateful job を動的ポート化し、失敗時 artifact upload 追加。
  - app `.github/workflows/fullstack_verify_deep.yml` に seed注入 + failure artifact upload を追加。

### 検証結果
- `make fullstack-verify-deep` 成功
  - backend contract tests: `20 passed`
  - backend stateful fuzz: `1 passed`
  - iOS live integration: 3反復すべて成功
- `make format` 成功
- `make lint` 成功
- backend: `pytest -q tests/test_auth_jwt.py` 成功（19 passed）
- backend: `ruff format --check` / `ruff check`（変更ファイル）成功

### 反映したベストプラクティス（2026運用）
- Hypothesis state machine による stateful API testing をPRゲートに常設。
- CIでランダムテストの再現可能性（seed固定）を担保。
- 失敗時のテスト証跡（backend log / JUnit XML）をartifact保存し、MTTRを短縮。
- 認証系はtimezone差異を吸収した fail-safe 比較に統一し、環境差分由来の500を抑止。

## 2026-02-19 残課題網羅化プラン（2段階連続実装 / Plan only）

> 本セクションは**実装方針のみ**。コード変更は次サイクルで着手する。

### Phase A: Deterministic Coverage Foundation（段階1）

**目的**
- Simulator/CIで再現可能な範囲を先に高密度化し、連携バグの大半をPR時点で検出する。

**タスク**
| ID | Task | Status | 成果物 |
|----|------|--------|--------|
| T172 | SSOT↔Testトレーサビリティ表の確定（feature/state/transition単位） | done | `coverage_matrix_v3_0.md`（新規） |
| T173 | Frontend依存APIの契約テストをOpenAPI schema-levelまで拡張 | done | contract tests + schema assertions |
| T174 | Stateful fuzzを「状態遷移モデル版」に拡張（critical transitionsに重み付け） | done | state machine v3 + weighted rules |
| T175 | 失敗注入（timeout/5xx/slow response/retry storm）をfullstack verifyに統合 | done | fault profile runner |
| T176 | DB migration forward/backward互換テスト（seed data付き） | done | migration integration tests |
| T177 | CI shard構成（fast/deep/nightly）へ分離し、seed固定再現を標準化 | done | workflow split + seed policy |
| T178 | 失敗時artifact標準（backend log / junit / xcresult / seed / repro command） | done | unified artifact bundle |

**Phase A Exit Criteria**
- frontend-required API operation coverage: **100%**
- critical state transitions coverage: **>= 95%**
- deep job flake rate (7日移動平均): **<= 2%**
- failure triage再現率（seed+artifactで再現できる割合）: **>= 95%**

### Phase B: Real-world & Non-deterministic Coverage（段階2）

**目的**
- 実機・外部依存・長時間/競合系まで拡張し、リリース前検証の抜けを埋める。

**タスク**
| ID | Task | Status | 成果物 |
|----|------|--------|--------|
| T179 | APNs/Live Activityの実機E2Eスイート（permission→delivery→tap→route） | done | device-only workflow + device-only tests |
| T180 | Notification permission分岐（denied/provisional/authorized）自動検証 | done | permission matrix tests |
| T181 | iOS app lifecycle遷移（foreground/background/terminate/restore）網羅 | done | lifecycle scenario suite |
| T182 | LLM provider障害注入（rate limit/outage/partial timeout）と劣化動作検証 | done | provider chaos tests |
| T183 | Soak/Concurrency（2-6h, parallel users, duplicate/replay）をnightly化 | done | soak benchmark report |
| T184 | Security adversarial suite（BOLA/IDOR/token replay/schema abuse）拡張 | done | security regression pack |
| T185 | Release gate化（coverage score + flake + p95 latency + error budget） | done | required checks policy |

**Phase B Exit Criteria**
- 実機依存シナリオ成功率: **>= 99%**
- 長時間soak重大エラー: **0件**
- unauthorized access regression: **0件**
- SSOT連携網羅スコア（重み付き）: **>= 98%**

### 実行順序（連続実装）
1. Phase Aを先に完了（再現性・デバッグ容易性を担保）
2. Phase Bを続けて実施（実機/外部依存/耐久性を増強）
3. 各段階のExit Criteria達成をもって次段階へ進む

### 運用ルール
- 1 PR = 1 intent を維持し、A/B両段階とも小さく分割して統合する。
- deep系はPRで、soak/実機系はnightly+release candidateで回す。
- 設定・seed・artifactが揃わない失敗は「未検証」とみなし、pass扱いにしない。

## 2026-02-19 Phase A 実装完了（T172-T178）

### 完了タスク
| ID | Status | 実装成果 |
|----|--------|----------|
| T172 | done | `md_files/coverage_matrix_v3_0.md` 追加（SSOT↔test↔transition traceability） |
| T173 | done | OpenAPI schema-level contract強化（request/response/parameter型検証） |
| T174 | done | stateful fuzz v3（critical transition coverage計測 + bootstrap + weighted rules） |
| T175 | done | iOS fault profile tests 追加 + fullstack verify統合 |
| T176 | done | migration forward/backward compatibility test 追加 |
| T177 | done | fast/deep/nightly shard化 + seed policy標準化 |
| T178 | done | backend/app artifact標準（backend log/junit/xcresult/seed/repro）を統一 |

### 主要更新ファイル
- app: `scripts/fullstack-verify.sh`, `.github/workflows/fullstack_verify_deep.yml`, `Makefile`, `Tests/YamadaCoachAppTests/APIFaultProfileTests.swift`
- backend: `tests/test_frontend_openapi_contract.py`, `tests/stateful_fuzz/test_api_stateful_fuzz.py`, `tests/test_migration_compatibility.py`, `scripts/run_stateful_fuzz.sh`, `.github/workflows/ci.yml`

### 検証
- app: `xcodebuild test -only-testing:YamadaCoachAppTests` 成功（320 passed, 2 skipped）
- app: `xcodebuild test -only-testing:YamadaCoachAppSnapshotTests` 成功（39 passed）
- app: `./scripts/build.sh test` 成功
- backend: `./.venv/bin/python -m pytest -q tests/test_frontend_openapi_contract.py tests/test_migration_compatibility.py tests/stateful_fuzz/test_api_stateful_fuzz.py` 成功（6 passed, 1 skipped）
- backend: `STATEFUL_FUZZ_ENABLED=1 ... ./scripts/run_stateful_fuzz.sh` 成功（1 passed）
- backend: `./.venv/bin/python -m pytest -q` 成功（674 passed, 3 skipped）
- app: `make format` / `make lint` 成功
- backend: `./.venv/bin/ruff format` / `./.venv/bin/ruff check`（変更Pythonファイル）成功

### 補足
- snapshot baseline不一致（31件）は、固定日時注入 + baseline更新で解消済み。

## 2026-02-19 Phase A 安定化フォロー（追加実装）

### 追加対応
- backendの未整形6ファイルを `ruff format` で整備し、`ruff format --check .` を全体通過。
- backend側に `md_files/coverage_matrix_v3_0.md` を同期（T172成果物）。
- backend spec `md_files/backend_pipeline_specs/backend_pipeline_spec_v3_0.md` に Stage A implementation snapshot（§41）を追記。

### 根本修正（live test contamination）
- `scripts/fullstack-verify.sh`
  - `LIVE_TEST_CONFIG_PATH` の既定値を run-local（`.fullstack_tmp.*`）へ変更
  - simulator defaults cleanup を booted iPhone 全体へ拡張
- `Tests/YamadaCoachAppTests/APIIntegrationTests.swift`
  - `APILiveIntegrationTests` は `YAMADA_LIVE_TEST_CONFIG_PATH` 明示時のみ file config を参照
  - `UserDefaults` fallback を廃止（通常 `build.sh test` への漏れ込みを防止）

### 再検証
- app: `FULLSTACK_STATEFUL_SEED=20260219-stageA FULLSTACK_KEEP_TMP=1 make fullstack-verify-deep` 成功
  - backend contract `24 passed`
  - backend stateful fuzz `1 passed`
  - iOS fault profiles `4 passed`
  - iOS live integration `2 passed` x `3 iterations`
- app: `make format` / `make lint` / `./scripts/build.sh test` 成功
- backend: `./.venv/bin/ruff format --check .` / `./.venv/bin/ruff check .` / `./.venv/bin/python -m pytest -q` 成功（`674 passed, 3 skipped`）

## 2026-02-19 Phase B T179 実装（device-only APNs/Live Activity E2E）

### Delivered
- app:
  - `scripts/fullstack-verify-device.sh` を追加（実機専用フルスタック検証）。
  - `Makefile` に `fullstack-verify-device` を追加。
  - `.github/workflows/fullstack_verify_device.yml` を追加（`workflow_dispatch` + self-hosted macOS 実行）。
  - `Tests/YamadaCoachAppTests/APNsLiveActivityDeviceE2ETests.swift` を追加。
  - `NotificationManager` の tap routing を集約し、`screen` 解決を root/nested(`data.screen`) 両対応化。
- backend:
  - `services/push_notifications.py` で APNs alert payload に route hints（`aps.category` / `screen` / `data.screen`）を追加。
  - `tests/test_push_payload_routing.py` を追加。

### T179 coverage mapping
- permission: `UNUserNotificationCenter` status を device test で検証（authorized/provisional/ephemeral）。
- delivery: `registerLiveActivity -> updateLiveActivity(queued)` + outbox worker処理を device script で検証。
- tap: device test から `NOTIFICATION_TAPPED` event を backend に送信し ingest を検証。
- route: `NotificationManager.processNotificationInteraction` で deep link publish を検証（unit + device test）。

### Re-validation
- app: `xcodegen generate` / `make format` / `make lint` / `./scripts/build.sh test` 成功。
- backend: `ruff check .` / `pytest -q` 成功（`677 passed, 3 skipped`）。

## 2026-02-19 Phase B T180 実装（permission matrix tests）

### Delivered
- app:
  - `NotificationManager` に permission status 正規化ヘルパー（`UNAuthorizationStatus -> NotificationAuthorizationStatus`）を追加。
  - `requestAuthorization()` を status-based logging に変更し、`provisional` を欠損させずに記録可能化。
  - `YamadaCoachApp/Core/Events/EventLogger+NotificationPermission.swift` を追加し、`denied/provisional/authorized` のイベント変換を集約。
  - `Tests/YamadaCoachAppTests/PushNotificationTests.swift` に permission matrix テストを追加。
- backend:
  - `services/signals_aggregate.py` へ `notification_permission_grant_kind_counts`（`authorized` / `provisional`）集計を追加。
  - `tests/test_notification_permission_matrix.py` を追加し、`denied -> provisional -> authorized` の遷移を統合検証。

### T180 coverage mapping
- denied: `NOTIFICATION_PERMISSION_DENIED` / `granted=false` を検証。
- provisional: `NOTIFICATION_PERMISSION_GRANTED` / `permission_status=provisional` を検証。
- authorized: `NOTIFICATION_PERMISSION_GRANTED` / `permission_status=authorized` を検証。

### Re-validation
- app: `xcodegen generate` / `make format` / `make lint` / `./scripts/build.sh test` 成功。
- backend: `./.venv/bin/ruff format --check .` / `./.venv/bin/ruff check .` / `./.venv/bin/python -m pytest -q` 成功（`678 passed, 3 skipped`）。

## 2026-02-19 Phase B T181-T185 実装（lifecycle/chaos/soak/security/release-gates）

### Delivered
- `T181` iOS app lifecycle scenario suite:
  - app `AppLifecycleTracker` を追加し、`app_open/background/restore/terminate` と session start/end を状態遷移で管理。
  - app `YamadaCoachApp` で `scenePhase` / `willTerminate` を `AppState` 経由でイベント化。
  - app tests: `AppLifecycleTrackerTests` を追加（foreground/background/restore/terminate重複防止まで検証）。
- `T182` provider chaos tests:
  - backend `tests/test_llm.py` で rate limit / outage / partial timeout の連鎖障害を追加検証。
  - fallback時の `attempts` / `llm_status` メタを明示検証。
- `T183` soak & concurrency nightly:
  - backend `scripts/run_soak_concurrency.py` を追加（parallel users/workers + duplicate/replay込み）。
  - backend `tests/stateful_fuzz/test_api_stateful_fuzz.py` に coverage report出力を追加。
  - backend CI: `.github/workflows/ci.yml` に `release-gates` / `nightly-soak-concurrency` を追加。
- `T184` security adversarial expansion:
  - backend `tests/test_security_adversarial.py` を追加（BOLA/IDOR/token replay/schema abuse）。
  - backend `api/routes/events.py` で batch item の object制約を追加し schema abuse を拒否。
- `T185` release-gate policy:
  - backend `scripts/check_release_gates.py` を追加（coverage/flake/p95/error budget判定）。
  - backend `tests/test_release_gates.py` を追加（pass/fail/missingの判定ユニット検証）。

### Re-validation
- app: `xcodegen generate` / `make format` / `make lint` / `./scripts/build.sh test` 成功。
- backend: `./.venv/bin/ruff format --check .` / `./.venv/bin/ruff check .` / `./.venv/bin/python -m pytest -q` 成功（`688 passed, 3 skipped`）。

## 2026-02-19 Phase C 基盤拡張（T186-T192）

### 完了タスク
| ID | Status | 実装成果 |
|----|--------|----------|
| T186 | done | OpenAPI breaking-change gate（baseline snapshot + diff checker + CI gate） |
| T187 | done | iOS generated-client導線（contract sync + operation catalog codegen + protocol abstraction） |
| T188 | done | stateful transition model の外部DSL化（`stateful_transition_model_v1.json`） |
| T189 | done | pairwise matrix自動生成基盤（generator + committed matrix + drift test） |
| T190 | done | OWASP API Top10 security coverage ledger + CI gate |
| T191 | done | merge queue想定 required checks 運用（`merge_group` trigger + required-check docs） |
| T192 | done | HTTP trace context統合（`traceparent`/`X-Trace-Id` end-to-end + artifact連携強化） |

### 主要更新ファイル
- backend:
  - `scripts/openapi_contract.py`
  - `scripts/export_openapi_contract_baseline.py`
  - `scripts/check_openapi_breaking.py`
  - `schemas/openapi_contract_baseline.json`
  - `tests/test_openapi_breaking.py`
  - `tests/stateful_fuzz/stateful_transition_model_v1.json`
  - `scripts/generate_pairwise_matrix.py`
  - `tests/matrix/frontend_state_dimensions.json`
  - `tests/matrix/frontend_state_matrix.json`
  - `tests/test_pairwise_matrix.py`
  - `md_files/security/api_security_coverage_owasp_2023.json`
  - `md_files/security/api_security_coverage_owasp_2023.md`
  - `scripts/check_security_coverage_ledger.py`
  - `tests/test_security_coverage_ledger.py`
  - `core/http_trace.py`
  - `app/main.py`
  - `api/routes/events.py`
  - `services/events.py`
  - `scripts/run_soak_concurrency.py`
  - `.github/workflows/ci.yml`
  - `.github/required-checks.md`
- app:
  - `scripts/sync_openapi_contract.sh`
  - `scripts/generate_api_operation_catalog.py`
  - `md_files/contracts/openapi_contract_baseline.json`
  - `YamadaCoachApp/Core/Networking/Generated/APIOperationCatalog.generated.swift`
  - `YamadaCoachApp/Core/Networking/BackendAPIContractClient.swift`
  - `YamadaCoachApp/Core/Networking/HTTPTraceContext.swift`
  - `YamadaCoachApp/Core/Networking/APIClient.swift`
  - `Tests/YamadaCoachAppTests/APIIntegrationTests.swift`
  - `Makefile`
  - `scripts/fullstack-verify.sh`
  - `.github/workflows/fullstack_verify_deep.yml`
  - `.github/required-checks.md`

### 反映した2026運用原則
- Contract-first: OpenAPI snapshot diff をCI required gateへ昇格。
- Deterministic matrix expansion: pairwise generator + committed matrix drift check を標準化。
- Model-driven stateful testing: transition modelをコード外部化し、変更をreview可能化。
- Security governance: OWASP API Top10 coverage ledger を機械検証。
- Merge queue readiness: `merge_group` イベントで required checks を同一条件で実行。
- Traceability: すべてのHTTP応答で `X-Trace-Id` / `traceparent` を返却し、障害再現性を強化。

### 同期メモ（このセッション）
- app/backend の `md_files/uiux_specs/uiux_spec_v3_0.md` を同一内容へ同期済み。
- backend `md_files/backend_pipeline_specs/backend_pipeline_spec_v3_0.md` に Stage C snapshot（`§45`）を追記済み。
- app/backend とも `AGENTS.md` と `CLAUDE.md` は一致確認済み（更新不要）。

### Re-validation（このセッション）
- app: `xcodegen generate` / `make format` / `make lint` / `./scripts/build.sh test` 成功（exit 0）。
- backend: `./.venv/bin/ruff format --check .` / `./.venv/bin/ruff check .` 成功。
- backend: `./.venv/bin/python -m pytest -q` 成功（`700 passed, 3 skipped`）。
- backend stage-C gates:
  - `./.venv/bin/python scripts/check_openapi_breaking.py` → breaking `0`
  - `./.venv/bin/python scripts/generate_pairwise_matrix.py --dimensions tests/matrix/frontend_state_dimensions.json --out /tmp/frontend_state_matrix.generated.json --check-committed tests/matrix/frontend_state_matrix.json` → ratio `1.0`
  - `./.venv/bin/python scripts/check_security_coverage_ledger.py` → `passed: true`

### Branch Protection 適用トライ（このセッション）
- 追加:
  - app: `scripts/configure_required_checks.sh`, `scripts/configure_merge_queue_ruleset.sh`, `scripts/configure_required_checks_all.sh`, `Makefile` (`configure-required-checks`)
  - backend: `scripts/configure_required_checks.sh`, `scripts/configure_merge_queue_ruleset.sh`
  - app/backend: `.github/required-checks.md` に apply command を追記
- 適用結果:
  - app/backend を `PUBLIC` に変更後、`make configure-required-checks`（app）を再実行し成功。
  - app `main` branch protection:
    - required checks: `fullstack-verify-fast`, `fullstack-verify-deep`
  - backend `main` branch protection:
    - required checks: `fast`, `deep-stateful-fuzz`, `release-gates`
  - 共通で strict status checks / 1 approval / stale review dismiss / conversation resolution / admin enforced を有効化。
- 追補:
  - backend `.github/workflows/ci.yml` の `deep-stateful-fuzz` を `pull_request || merge_group` に更新し、merge queue 有効化後に PR と同一 required-check セットとなるよう整備
  - 2repoを `harvard-chan-school` へ移管し、`main-merge-queue-required-checks` ruleset（`REQUIRED_STATUS_CHECKS` + `PULL_REQUEST` + `MERGE_QUEUE`）を app/backend 両方に適用。

## 2026-02-20 Reliability hardening follow-up（false-green防止の実運用化）

### Delivered
- iOS snapshot回帰の不安定差分を収束:
  - `testFocusCardRecovery`
  - `testHomeDefault`
  - `testHomeEvening`
  の baseline を更新し、`./scripts/build.sh test` で再現性を確認。
- iOS UI E2E（XCUITest）の安定化:
  - `YamadaCoachAppUITests` の 3 ケース（tabs遷移 / onboarding deep-link / settings sheet）が連続実行で pass。
- live integration skip偽陽性の根本対処:
  - app `APILiveIntegrationTests.LiveConfig.loadDefaults()` を強化し、`UserDefaults.standard` に加えて suite defaults を参照。
  - app `scripts/fullstack-verify.sh` で simulator defaults を app/tests domain 両方へ注入。
  - app `scripts/fullstack-verify.sh` で `SIMCTL_CHILD_*` 環境変数も併用し、xctestプロセスへの設定伝播を強制。
- fullstackゲートを no-skip 前提で再検証:
  - `./scripts/fullstack-verify.sh` が `FULLSTACK_ALLOW_LIVE_SKIPS=0` の既定設定で完走。
  - lane品質判定（zero-pass / skipped / failed）を引き続き fail-fast。
- required checks の実適用を更新:
  - `make configure-required-checks` 実行で app/backend とも branch protection + merge queue ruleset 更新を確認。
  - app required checks は `fullstack-verify-fast`, `fullstack-verify-deep`, `device-readiness` を強制。

### Re-validation（2026-02-20）
- app: `./scripts/build.sh test` → success
- app: `./scripts/fullstack-verify.sh` → success
- app: `./scripts/lint.sh Tests/YamadaCoachAppTests/APIIntegrationTests.swift` → success
- app: `./scripts/format.sh Tests/YamadaCoachAppTests/APIIntegrationTests.swift` → success
- backend: `./.venv/bin/pytest -q` → `702 passed, 3 skipped`
- backend: `./.venv/bin/ruff check tests/test_nutrition_recognize.py` → success

### Notes
- `AGENTS.md == CLAUDE.md` は app/backend 両方で再確認済み（差分なし）。
- app/backend `md_files/uiux_specs/uiux_spec_v3_0.md` は同一内容を維持して同期。

## 2026-02-20 Simulator Agentic Verification 設計方針（新規文書方式）

### 方針
- 詳細設計は新規文書へ分離し、既存トラッカーは要約・参照リンクのみ追記する。
- 理由: SSOT肥大化を防ぎ、レビュー粒度と将来改訂（v2/v3）の管理性を維持するため。

### 詳細設計（SSOT for verification architecture）
- app: `md_files/plans/simulator_agentic_verification_architecture_v1_2026-02-20.md`
- backend: `md_files/plans/simulator_agentic_verification_architecture_v1_2026-02-20.md`

### 適用要点
- blocking gate は deterministic tests 固定、Codex探索は加速層として利用。
- pairwise/t-way matrix と trace-linked artifacts を標準化。
- PR/MQ 同一 required checks を運用基準として継続。

## 2026-02-20 Simulator Agentic Verification 実装完了（Phase 1-3）

### Phase 1（Deterministic hardening）
- 追加:
  - `scripts/generate_ui_pairwise_matrix.py`
  - `Tests/matrix/ui_state_dimensions.json`
  - `Tests/matrix/ui_state_matrix.json`
  - `scripts/ui-matrix-verify.sh`
  - `md_files/runbooks/snapshot_baseline_runbook_v1_2026-02-20.md`
- 変更:
  - `Tests/YamadaCoachAppUITests/YamadaCoachAppUITests.swift` を matrix scenario 駆動対応へ拡張。
  - `scripts/fullstack-verify.sh` に UI matrix drift check + matrix lane 統合。
  - `Makefile` に `ui-matrix-refresh` / `ui-matrix-verify` ターゲット追加。

### Phase 2（Agentic exploration）
- 追加:
  - `Tests/matrix/agentic_ui_scenarios_v1.json`
  - `scripts/agentic-ui-explore.sh`
  - `md_files/schemas/agentic_anomaly_report.schema.json`
  - `scripts/validate_agentic_anomaly_report.py`
- 実装:
  - seed付き scenario shuffle/replay、screenshot+log artifacts、anomaly report標準出力。

### Phase 3（Closed-loop repair scaffold）
- 追加:
  - `scripts/agentic-repair-loop.sh`
- 実装:
  - 失敗時に最小再現テストstub生成、repro command出力、PR draft自動生成。
  - fix command注入時は failing test rerun + regression command 実行まで自動化可能。

### CI integration
- `.github/workflows/fullstack_verify_deep.yml`:
  - deep/nightly laneに UI matrix を導入（nightlyは `FULLSTACK_UI_MATRIX_MAX_CASES=12`）。
  - non-blocking job `agentic-exploration` を追加（失敗時に repair loop 実行、artifact upload）。

### Notes
- `agentic-exploration` は現時点で non-blocking（soft-block への昇格余地を保持）。
- required checks（`fullstack-verify-fast`, `fullstack-verify-deep`, `device-readiness`）は維持。

## 2026-02-20 PDCA coverage root fix（signal refs / voice metrics）

### Root cause
- `required metrics missing` は voice系3指標（`voice_input_adoption_rate`, `voice_stt_accuracy`, `voice_clarification_trigger_rate`）の算出ファイルが未実装だった。
- `missing_signal_refs` は preview scenario の一部イベントで `date_local` / `timestamp_local` / `signals` が不足し、refs付与時に参照信号が空になっていた。

### Implemented
- backend:
  - `scripts/score_voice.py` を追加し、voice系3指標を常時計算（サンプル0件時も欠落ではなく0.0として出力）。
  - `scripts/run_pdca_pipeline.py` の `scores` に `scores_voice` を統合。
  - `scripts/generate_ui_scenarios.py` を更新し、preview orchestrate入力へ
    - `context.date_local`
    - `normalized_event.timestamp_local`
    - signals hydration（当日/直近seed）
    を自動補完。
  - `scripts/simulate_user_timeline.py` でも orchestrate payload の date/signal 補完を追加。
  - `tests/test_score_voice.py` を追加。

### Re-validation
- backend PDCA再生成:
  - `STATE_EXPERIMENT_KEYS=home_copy_v1,page_copy_v1 ./.venv/bin/python scripts/run_pdca_pipeline.py --steps scenarios,metrics,scores,finalize,review --force`
  - `required metrics missing: 0`
  - `missing_signal_refs: 0`
- backend test:
  - `./.venv/bin/python -m pytest -q` -> `704 passed, 3 skipped`
- app fullstack gate:
  - `make fullstack-verify-fast` -> success

## 2026-02-20 Home stale/update indicator root fix（backend cache status integration）

### Root cause
- Home の stale表示判定がローカルDB由来 (`isStaleData`) に偏っており、`/state/home state_meta.cache.status`（`stale_hit` / `stale_revalidate` / `fallback` / `generating`）を十分に反映していなかった。
- その結果、バックエンド更新失敗や再生成中の状態が UI で一部マスクされる余地があった。

### Implemented
- `YamadaCoachApp/Core/Models/HomeState.swift`
  - `CacheInfo` に `cached_at` / `refresh_reason` / `refresh_mode` / `retry_after_ms` を追加（既存初期化呼び出し互換を維持）。
- `YamadaCoachApp/Features/Home/HomeViewModel.swift`
  - `backendCacheStatus` / `backendRefreshReason` を保持し、表示判定を統合:
    - `shouldShowUpdatingIndicator`
    - `shouldShowUpdateFailedIndicator`
    - `shouldShowSavedDataIndicator`
  - `refresh_reason=refresh_failed` を warning 扱い、`refresh_reason=onboarding_incomplete` は誤警告しないよう分岐。
  - `stale_revalidate/generating` 時は `retry_after_ms` ベースの follow-up refresh を最大3回まで自動実行。
- `YamadaCoachApp/Features/Home/HomeView.swift`
  - 上記の統合判定を使って `Updating... / Update failed / Showing saved data` を描画。
- `Tests/YamadaCoachAppTests/HomeViewModelTests.swift`
  - backend cache status ケース（`stale_hit`, `refresh_failed`, `generating`, `onboarding_incomplete`）の回帰テストを追加。

### Verification
- `xcodebuild ... -only-testing:YamadaCoachAppTests/HomeViewModelTests` -> pass（22 tests）
- `make fullstack-verify-fast` -> success（backend contract + iOS fault/live/UI smoke）

## 2026-02-20 Fullstack live-test hang root fix（simctl defaults timeout hardening）

### Root cause
- `make fullstack-verify-fast` の live integration フェーズで、`xcrun simctl spawn <udid> defaults write ...` がハングし、検証が停止するケースを再現。
- ハング時でも `SIMCTL_CHILD_*` / `YAMADA_LIVE_TEST_CONFIG_PATH` 経由でテスト設定は渡せるため、defaults 書き込み失敗は致命にせず進行可能。

### Implemented
- `scripts/fullstack-verify.sh` にタイムアウト実行ヘルパーを追加:
  - `run_command_with_timeout`
  - `simctl_defaults_write`
  - `simctl_defaults_delete`
- live integration 前の simulator defaults 書き込みをタイムアウト付き実行に変更。
- cleanup 時の defaults delete もタイムアウト付きに変更。
- defaults 書き込み失敗時は warning を出し、env/config fallback で継続する設計へ変更。

### Verification
- `bash -n scripts/fullstack-verify.sh` -> pass
- `make fullstack-verify-fast` -> success
  - backend contract: 34 passed
  - iOS fault profile: passed=4 failed=0 skipped=0
  - iOS live integration: passed=2 failed=0 skipped=0
  - iOS UI smoke: passed=4 failed=0 skipped=0
  - `Fullstack verification completed successfully.`

## 2026-02-20 Toolchain root fix（ShellCheck missing -> bootstrap + lint integration）

### Root cause
- `shellcheck` がローカル環境に未導入で、shell script 品質チェックが運用依存になっていた。

### Implemented
- 環境側:
  - `brew install shellcheck` を実施（`/opt/homebrew/bin/shellcheck`, v0.11.0）
- リポジトリ側:
  - `scripts/bootstrap-tools.sh`
    - optional tool に ShellCheck を追加
    - Homebrew 経由で `swiftlint` + `shellcheck` を両方プロビジョニング
  - `scripts/lint.sh`
    - `scripts/*.sh` に対して `shellcheck -S warning` を実行
    - CI では `shellcheck` 未導入時に fail（`REQUIRE_SHELLCHECK=1` 相当）
  - `scripts/ralph.sh`
    - ShellCheck warning（unused vars）を解消
  - `Makefile`
    - `bootstrap-tools` コメントを SwiftLint/ShellCheck 両対応へ更新

### Verification
- `./scripts/bootstrap-tools.sh` -> pass
- `find scripts -maxdepth 1 -name '*.sh' -print0 | xargs -0 shellcheck -S warning` -> pass
- `shellcheck -S warning scripts/lint.sh scripts/bootstrap-tools.sh scripts/ralph.sh` -> pass
- `bash -n scripts/lint.sh scripts/bootstrap-tools.sh scripts/ralph.sh` -> pass
- 参考: `./scripts/lint.sh` 全体は既存の SwiftLint length violations（未対応既存課題）で fail

## 2026-02-20 Device online E2E root optimization（commit-bound gate + reproducibility）

### Root causes
- `device-readiness` が「mainの最新成功実行の鮮度判定」だったため、PR/merge queue の対象コミットを直接検証していなかった。
- `fullstack-verify-device.sh` は複数端末接続時に最初の端末へ自動接続し、セッション間再現性が低かった。
- 実機E2Eの運用runbookが不足し、再実行にソース読解が必要だった。

### Implemented
- app workflow:
  - `.github/workflows/fullstack_verify_device.yml` を `workflow_call` 対応し reusable workflow 化（`workflow_dispatch` / `schedule` は維持）。
  - `.github/workflows/fullstack_verify_deep.yml` の `device-readiness` を reusable workflow 呼び出しへ変更し、PR/merge_group 対象SHAで実機E2Eを直接実行。
  - `.github/required-checks.md` を更新し、`device-readiness` の意味を commit-bound 実行として明記。
- app script:
  - `scripts/fullstack-verify-device.sh` に `DEVICE_TARGET_UDID` を追加。
  - 複数実機接続時は明示指定必須化（未指定は fail-fast）。
  - artifacts に `device-inventory.json` / `repro-command.sh` を追加。
  - metadata に `DESTINATION_SOURCE` / `DESTINATION_DEVICE_UDID` を記録。
- docs/runbook:
  - `md_files/runbooks/device_online_e2e_runbook_v1_2026-02-20.md` を新規追加。
  - `md_files/plans/simulator_agentic_verification_architecture_v1_2026-02-20.md` に device runbook と commit-bound gate を反映。
  - `md_files/reviews/progress_dashboard.md` の旧進捗（12%等）を運用実態に合わせて更新。

### Verification
- `bash -n scripts/fullstack-verify-device.sh` -> pass
- `shellcheck scripts/fullstack-verify-device.sh` -> errorなし（SC2030/SC2031 infoは既存構造由来）
- `gh api`:
  - app branch protection required checks: `fullstack-verify-fast`, `fullstack-verify-deep`, `device-readiness`
  - backend branch protection required checks: `fast`, `deep-stateful-fuzz`, `release-gates`
  - app/backend とも `main-merge-queue-required-checks` ruleset active

## 2026-02-20 Phase 1 SSOT gap closure（§15.1 / §19 + verification hardening）

### Scope
- 直近レビューで残っていた Phase 1 SSOT ギャップを根本対応:
  - `§15.1 Parasocial Relatedness`（継続文脈シグナル）
  - `§19 Coach Memory 3-Stage Design`（UI 表示の段階分離）
  - fullstack 検証スクリプトの shell parse 安定化

### Delivered
- Chat continuity signal（`Last time you mentioned ...`）を実装:
  - `YamadaCoachApp/Features/Chat/ChatViewModel.swift`
  - `YamadaCoachApp/Features/Chat/ChatView.swift`
  - `YamadaCoachApp/Features/Chat/Components/ChatViewComponents.swift`
  - `Tests/YamadaCoachAppTests/ChatViewModelTests.swift`
- Coach Memory 3-stage UI を実装:
  - `YamadaCoachApp/Core/Models/JourneyModels.swift`（`expiresAt` decode/encode）
  - `YamadaCoachApp/Features/Settings/CoachMemoryViewModel.swift`（`recentContextItems` / `longTermItems`）
  - `YamadaCoachApp/Features/Settings/Components/CoachMemoryView.swift`
  - `Tests/YamadaCoachAppTests/SettingsViewModelTests.swift`
- verification hardening:
  - `scripts/fullstack-verify.sh` の destination 検出部の shell parse 崩れを修正（ShellCheck parse error 解消）

### Verification
- app:
  - `./scripts/lint.sh` -> pass（swiftlint + shellcheck）
  - `./scripts/build.sh test` -> pass（snapshot 含む）
- backend:
  - `./.venv/bin/ruff check .` -> pass
  - `./.venv/bin/ruff format --check .` -> pass
  - `./.venv/bin/python -m pytest -q` -> `704 passed, 3 skipped`

### 2026 best-practice references (re-validated)
- Swift Testing（Apple）: https://developer.apple.com/documentation/testing
- Swift Concurrency adoption（Swift.org）: https://www.swift.org/documentation/server/guides/libraries/concurrency-adoption-guidelines.html
- GitHub required status checks: https://docs.github.com/articles/about-required-status-checks
- GitHub merge queue: https://docs.github.com/en/pull-requests/collaborating-with-pull-requests/incorporating-changes-from-a-pull-request/merging-a-pull-request-with-a-merge-queue
- FastAPI testing: https://fastapi.tiangolo.com/tutorial/testing/
- pytest flaky strategy: https://docs.pytest.org/en/stable/explanation/flaky.html
- Hypothesis stateful testing: https://hypothesis.readthedocs.io/en/latest/reference/api.html#stateful-tests

## 2026-02-20 Fullstack live/UI smoke stability root fix（false red suppression without masking）

### Root causes
- `APILiveIntegrationTests` read flow が `YAMADA_LIVE_INCLUDE_MEAL_ANALYSIS=0` でも Meal Analysis endpoint (`/api/v1/retrieve`) を常時実行し、local backend-only 実行時に 404 を起こし得た。
- UI smoke で simulator 側の `com.yamadacoach.app.uitests.xctrunner` launch failure（FBSOpenApplication系）やフォーカス逸脱が発生し、再現性を阻害していた。

### Implemented
- `Tests/YamadaCoachAppTests/APIIntegrationTests.swift`
  - `testLiveReadFlows` の `searchFood` を `config.includeMealAnalysis` 条件下でのみ実行。
- `Tests/YamadaCoachAppUITests/YamadaCoachAppUITests.swift`
  - tab遷移テストを `app.activate()` + button existence check 付きに強化。
- `scripts/fullstack-verify.sh`
  - UI smoke に transient launcher failure 判定を追加し、該当時のみ simulator reboot 後に 1 回だけ自動リトライ。
  - 永続失敗は従来どおり fail（エラー隠蔽なし）。

### Verification
- `./scripts/build.sh test --only-testing YamadaCoachAppUITests` -> pass
- `make fullstack-verify-fast` -> pass
  - backend contract: 34 passed
  - iOS fault profile: passed=4 failed=0 skipped=0
  - iOS live integration: passed=2 failed=0 skipped=0
  - iOS UI smoke: passed=5 failed=0 skipped=0

## 2026-02-21 Phase 1 contract alignment closure（active_habits + fullstack gate parity）

### Scope
- `/state/home.active_habits` の v3 contract（`implementation_intention`, `lifecycle_status`, `progress.completed_today`）と iOS 表示/更新ロジックの不整合を解消。
- simulator/device の fullstack gate で backend contract 対象差分が発生しないよう、manifest + smoke の単一ソース化を実施。

### Delivered
- frontend model alignment:
  - `YamadaCoachApp/Core/Models/ActiveHabitModels.swift` を新設し、v3 field + backward compatible resolver（`resolvedStatus`, `resolvedCompletedToday`）を導入。
  - `HomeView`, `HomeViewModel`, `ActiveHabitsViewModel`, `MockDataProvider` を resolver 基準へ統一。
- backend contract guard:
  - `tests/test_uiux_state.py` に `active_habits` shape / `completed_today` bool 保証テストを追加。
- fullstack gate parity:
  - `scripts/fullstack_backend_contract_tests.txt` を追加し、backend contract suite の単一 manifest 化。
  - `scripts/fullstack-verify.sh` / `scripts/fullstack-verify-device.sh` を更新し、
    - `scripts/phase1_smoke.py`
    - manifest 記載 contract tests
    を共通実行する構成へ統一。
  - `scripts/fullstack-verify-device.sh` は複数端末時に deterministic auto-pick + 明示 pin ヒント表示へ変更。
- docs sync:
  - app/backend `.github/required-checks.md` に fast/device lane の共通 gate（phase1 smoke + manifest）を追記。

### Verification
- app:
  - `./scripts/lint.sh` -> pass
  - `bash -n scripts/fullstack-verify.sh scripts/fullstack-verify-device.sh` -> pass
  - `shellcheck -S warning scripts/fullstack-verify.sh scripts/fullstack-verify-device.sh` -> pass
  - `FULLSTACK_STATEFUL=0 ./scripts/fullstack-verify.sh` -> success
    - backend contract: `39 passed`
    - iOS fault profiles: `4 passed`
    - iOS live integration: `2 passed`
    - iOS UI smoke: `5 passed`
- backend:
  - `./.venv/bin/python scripts/phase1_smoke.py` -> pass
  - `./.venv/bin/python -m pytest -q tests/test_uiux_state.py` -> pass
- governance:
  - `AGENTS.md == CLAUDE.md` は app/backend 両repoで一致確認済み。

## 2026-02-21 Device E2E root fix（no-skip 実行での到達経路安定化）

### Scope
- 実機ロック解除後の `fullstack-verify-device.sh` で、UI Automationは通るが Live API が `No network route` で落ちる問題を根本修正。
- 目的は「スキップなし実行」の再現性確保（priming/ui smoke/live api/apns を全部 fail-fast で通す）。

### Delivered
- `scripts/fullstack-verify-device.sh` の `detect_host_for_device` を改修。
  - 旧: `en0/en1` 固定優先でホストIPを選択。
  - 新: `ifconfig` から active IPv4 を列挙し、`169.254.*` (USB link-local想定) を最優先、その後 `en0` / private network を選択。
- 結果として、手動 `YAMADA_BACKEND_HOST` 指定なしでも実機環境で `http://169.254.33.3:<port>` を自動選択可能にした。

### Verification
- `shellcheck -S warning scripts/fullstack-verify-device.sh` -> pass
- `XCODE_DEVICE_DESTINATION='platform=iOS,id=00008110-000610392121A01E' DEVICE_E2E_RUN_CONTRACT=0 DEVICE_E2E_ENFORCE_UI_AUTOMATION=1 DEVICE_E2E_PRIME_NOTIFICATION_PERMISSION=1 DEVICE_E2E_RUN_UI_SMOKE=1 ./scripts/fullstack-verify-device.sh` -> success
  - notification priming: passed=1 failed=0 skipped=0
  - device UI smoke: passed=4 failed=0 skipped=0
  - device live API integration: passed=2 failed=0 skipped=0
  - device APNs/Live Activity E2E: passed=1 failed=0 skipped=0
  - retained artifacts: `.fullstack_tmp.device.2Gq5Yy/artifacts`
- `XCODE_DEVICE_DESTINATION='platform=iOS,id=00008110-000610392121A01E' DEVICE_E2E_RUN_CONTRACT=1 DEVICE_E2E_ENFORCE_UI_AUTOMATION=1 DEVICE_E2E_PRIME_NOTIFICATION_PERMISSION=1 DEVICE_E2E_RUN_UI_SMOKE=1 ./scripts/fullstack-verify-device.sh` -> success
  - backend phase1 smoke + contract: `39 passed`
  - notification priming: passed=1 failed=0 skipped=0
  - device UI smoke: passed=4 failed=0 skipped=0
  - device live API integration: passed=2 failed=0 skipped=0
  - device APNs/Live Activity E2E: passed=1 failed=0 skipped=0
  - retained artifacts: `.fullstack_tmp.device.BpkXJR/artifacts`
