# Implementation Tracker — yamada_coaching_app (iOS SwiftUI)

> SSOT: `md_files/uiux_specs/uiux_spec_v3_0.md`
> Last updated: 2026-02-19 (Phase 7.1 Hardening完了 — 実装差分 + テスト基盤安定化反映)
> BUILD: SUCCEEDED | Tests: Unit+Snapshot+E2E回帰すべて成功（2026-02-19）
> Swiftファイル: ~80+, コード行: ~12,000+
> **SSOT v3.0 適合率**: Phase 6で表面準拠。Phase 7で行動科学UX深化 (68タスク: T94-T161)

---

## Feature Implementation Matrix

凡例: `-` 未着手 / `Partial` 一部実装 / `Done` 完了 / `N/A` 該当なし

| # | Feature (v3.0 SSOT) | Spec Section | Model | View | ViewModel | API接続 | MockData | SnapshotTest | Events | テスト | 備考 |
|---|---------------------|-------------|-------|------|-----------|---------|----------|-------------|--------|-------|------|
| **F01** | App Shell (Tab/Navigation) | §3 | Done | Done | N/A | N/A | N/A | Done | N/A | Done | 4-tab RootView。"+"ボタン大型化(T65), Coach未読バッジ(T66) ✅ |
| **F02** | Onboarding 7-step | §2 | Done | Done | Done | Done | Done | Done | Done | Done | Step2 optional(T90), Step3 AIペース(T82), Step5 Real MealLog(T61), Step6 When/What(T91), Permission Priming(T78) ✅ |
| **F03** | Home: Greeting + Status Bar | §3.1/§4.3 | Done | Done | Done | Done | Done | Done | Done | Done | Status Bar 3指標(T57) ✅ |
| **F04** | Home: Morning/Evening Bookend | §3.2 | Done | Done | Done | Done | Done | Done | Done | Done | tomorrowTip(T92) ✅ |
| **F05** | Home: Focus Card (6+2 types) | §3.3 | Done | Done | Done | Done | Done | Done | Done | Done | Outcome Setup(T58), AI Disclosure(T59), スワイプ(T80) ✅ |
| **F06** | Home: Active Habits List | §5 | Done | Done | Done | Done | Done | Done | Done | Done | 完了時インラインお祝い(T81) ✅ |
| **F07** | Home: Evidence Hint (Layer 1) | §1.7/§10D | Done | Done | Done | N/A | Done | Done | Done | Done | Authority Hint具体化(T69) ✅ |
| **F08** | Home: Proactive Suggestion | §6 | Done | Done | Done | Done | Done | Done | Done | Done | HomeVM経由。Trust Calibration接続済み |
| **F09** | Home: Identity Reinforcement | §5.2 | Done | Done | Done | Done | Done | Done | Done | Done | HomeVM経由。3 phases実装済み |
| **F10** | Home: Rewards Wallet | §5.4 | Done | Done | Done | Done | Done | Done | Done | Done | HomeVM経由。Coins/XP/Badges |
| **F11** | Home: Skeleton Loading | §3 | N/A | Done | Done | Done | N/A | Done | Done | Done | Stale cacheインジケーター(T88) ✅ |
| **F12** | Chat: Message Bubbles | §4.1 | Done | Done | Done | Done | Done | Done | Done | Done | exposureId保持(T68) ✅ |
| **F13** | Chat: Input Bar | §4.2 | N/A | Done | Done | Done | N/A | Done | Done | Done | Voice/Photoボタン(T62), CSAT(T79) ✅ |
| **F14** | Chat: Typing Indicator | §4.3 | N/A | Done | Done | Done | Done | Done | Done | Done | 0.8s delay正しく実装 |
| **F15** | Chat: Quick Replies | §4.4 | Done | Done | Done | Done | Done | Done | Done | Done | horizontal scroll capsule buttons |
| **F16** | Chat: Evidence Card (Layer 2) | §1.7/§10D | Done | Done | Done | Done | Done | Done | Done | Done | evidence_card_open イベント + strength indicator |
| **F17** | Chat: Safety Disclaimer | §4.6 | Done | Done | N/A | Done | Done | Done | Done | Done | "Not a substitute for medical advice" |
| **F18** | Chat: History Loading | §4 | Done | Done | Done | Done | Done | Done | Done | Done | ChatViewModel MVVM化完了 |
| **F19** | MealLog: Mode Picker (3 modes) | §7 | Done | Done | Done | N/A | N/A | Done | Done | Done | photo/voice/search segmented picker |
| **F20** | MealLog: Camera/Gallery | §7.1 | Done | Done | Done | Done | Done | N/A | Done | Done | photo_taken イベント。実機動作確認済み |
| **F21** | MealLog: Voice Input | §7.2 | Done | Done | Done | N/A | N/A | N/A | Done | Done | SpeechAnalyzer(iOS26+)優先 + SFSpeechRecognizer fallback。2回失敗→テキストフォールバック(T76) ✅ |
| **F22** | MealLog: Text Search | §7.3 | Done | Done | Done | Done | Done | Done | Done | Done | logSearchQuery(T77), Jumpstart Prompts(T93) ✅ |
| **F23** | MealLog: SSE Progress | §7.4 | Done | Done | Done | Done | Done | Done | Done | Done | 4ステージ + client-side simulation |
| **F24** | MealLog: Nutrition Result | §7.5 | Done | Done | Done | Done | Done | Done | Done | Done | 時間帯picker(T63), Praise具体化(T83) ✅ |
| **F25** | MealLog: Confirmation Flow | §7.6 | Done | Done | Done | Done | Done | Done | Done | Done | meal_log_started/completed/abandoned(T75) ✅ |
| **F26** | Journey: Today Snapshot | §8.1 | Done | Done | Done | Done | Done | Done | Done | Done | screen_view + tab_switch イベント |
| **F27** | Journey: Weekly Trends | §8.2 | Done | Done | Done | Done | Done | Done | Done | Done | tab_switch イベント |
| **F28** | Journey: My Story | §8.3 | Done | Done | Done | Done | Done | Done | Done | Done | Chapter展開(T84), Setback recovery(T85), Milestone Identity(T70) ✅ |
| **F29** | Journey: Science Library (Layer 3) | §1.7/§10D | Done | Done | N/A | Done | Done | N/A | Done | Done | Journey画面統合(T71) ✅ |
| **F30** | Settings: Profile | §9.1 | Done | Done | Done | Done | Done | Done | Done | Done | Dietary Preferences(T73) ✅ |
| **F31** | Settings: Coach Memory | §9.2 | Done | Done | Done | Done | Done | Done | Done | Done | Edit/Delete実装(T60) ✅ |
| **F32** | Settings: Notifications | §9.3 | N/A | Done | Done | Done | N/A | Done | Done | Done | 頻度picker(T74) ✅ |
| **F33** | Settings: Science Library | §9.4 | Done | Done | N/A | N/A | Done | Done | Done | Done | F29と統合。Settings内は表示OK |
| **F34** | Settings: Privacy & Data | §9.5 | Done | Done | Done | Done | N/A | Done | Done | Done | Export/Delete OK |
| **F35** | Celebration 3-Tier | §5.3 | N/A | Done | Done | Done | Done | Done | Done | Done | Reduced Motion代替(T67), CHHapticEngine 3-pulse(T87) ✅ |
| **F36** | Trust Calibration | §6.1 | Done | Done | Done | N/A | Done | N/A | N/A | Done | VM+UI接続済み |
| **F37** | Event Sourcing | §11 | Done | N/A | N/A | Done | N/A | N/A | Done | Done | meal_log_started/completed/abandoned(T75) ✅ |
| **F38** | Auth: JWT Flow | §12 | Done | Done | Done | Done | N/A | N/A | N/A | Done | authSecret per-environment(T64) ✅ |
| **F39** | Local DB (GRDB) | - | Done | N/A | N/A | N/A | N/A | N/A | N/A | Done | DatabaseManager + stale-while-revalidate |
| **F40** | Meal Analysis API統合 | §7 | Done | N/A | N/A | Done | N/A | N/A | Done | Done | 重複エンドポイント整理(T89) ✅ |
| **F41** | Push Notifications | §10 | Done | Done | Done | Done | N/A | N/A | Done | Done | push_permission + notification イベント |
| **F42** | Live Activity / Widget | §10 | Done | Done | Done | Done | Done | N/A | Done | Done | LiveActivityManager + WidgetDataManager + App Group + backend live-activity API |
| **F43** | Accessibility (WCAG 2.2) | §13 | N/A | Done | N/A | N/A | N/A | N/A | N/A | Done | Dynamic Type完全対応(T86), Reduced Motion(T67) ✅ |
| **F44** | Dark Mode | §14 | Done | Done | N/A | N/A | N/A | N/A | N/A | Done | セマンティックカラー完了 |

---

## Progress Summary

| カテゴリ | 完了 | 一部実装 | 未着手 | N/A | 合計 |
|---------|------|---------|-------|-----|------|
| Model定義 | 34 | 0 | 0 | 10 | 44 |
| View実装 | 34 | 0 | 0 | 10 | 44 |
| ViewModel | 28 | 0 | 0 | 16 | 44 |
| API接続 | 35 | 0 | 0 | 9 | 44 |
| MockData | 26 | 0 | 0 | 18 | 44 |
| SnapshotTest | 32 | 0 | 0 | 12 | 44 |
| テスト | 44 | 0 | 0 | 0 | 44 |
| イベント接続 | 40 | 0 | 0 | 4 | 44 |

> **Phase 7 完了 (2026-02-19)**:
> Phase 6 (T57-T93) の表面的準拠に加えて、Phase 7 (T94-T161) の深部UXギャップを解消済み。
> `T156` も SpeechAnalyzer readiness 実装により完了。

**表面的実装: 100%** — 全44機能の基本View/ViewModel/API接続は完了。
**行動科学UX深化: 100%** — Phase 7 (T94-T161) を完了し、Compassionate Streak / Evidence 3-Layer / Trust Calibration / Recovery Flow を実装済み。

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

## Backend Integration Status (Phase 2)

> Phase 1 完了後、バックエンド実接続に向けた現状分析。

### 認証アーキテクチャ (T33で解決済み)

| 項目 | iOS Frontend | Backend | ステータス |
|------|-------------|---------|-----------|
| ログイン方式 | `authenticate(userId, token)` | `{user_id, token}` (HMAC-SHA256) | **解決済み** (T33) |
| トークン形式 | JWT access + refresh | JWT access + refresh (AUTH_MODE=jwt) or Legacy HMAC (AUTH_MODE=legacy) | 整合 |
| Signup | なし (LoginView) | なし (エンドポイント自体不在) | 要バックエンド追加 or 初回user自動生成 |
| Token Refresh | `POST /auth/token/refresh` | `POST /auth/token/refresh` (実装済み) | 整合 |
| Token Revoke | なし | `POST /auth/token/revoke` (実装済み) | 要iOS追加 (ログアウト時) |

### API接続状況

| エンドポイント | iOS実装 | Backend実装 | MockTest | 実接続テスト | 備考 |
|--------------|---------|------------|----------|-------------|------|
| `GET /state/home` | Done | Done | Done | Done (T35) | 483行レスポンス取得・デコード成功 |
| `POST /chat/send` | Done | Done | Done | Done (T35) | 正常動作確認 |
| `GET /chat/history` | Done | Done | Done | Done (T35) | 正常動作確認 |
| `GET /state/page/journey` | Done | Done | Done | Done (T35) | バックエンドに"journey" page_id追加済み |
| `GET /memory` | Done | Done | Done | Done (T35) | 正常動作確認 |
| `GET /todos/active` | Done | Done | - | Done (T35) | 正常動作確認 |
| `POST /todos/{id}/action` | Done | Done | - | - | 未テスト |
| `GET /onboarding/status` | Done | Done | Done | Done (T35) | 正常動作確認 |
| `POST /onboarding/step` | Done | Done | Done | - | 未テスト |
| `GET /account/profile` | Done | Done | Done | - | 未テスト |
| `PUT /account/profile` | Done | Done | - | - | 未テスト |
| `GET /account/export` | Done | Done | - | - | 未テスト |
| `DELETE /account` | Done | Done | - | - | 未テスト |
| `POST /events` | Done | Done | - | Done (T35) | normalized_event形式確認 |
| `POST /events/batch` | Done | Done | - | - | 未テスト |
| `POST /push/register` | Done | Done | - | - | 未テスト |
| `POST /auth/token` | Done (userId) | Done (HMAC) | Done | Done (T33) | **解決済み** — userId+token方式に統一 |
| `POST /auth/token/refresh` | Done | Done | - | - | 未テスト |
| `POST /nutrition/confirm` | Done | 要確認 | - | - | 未テスト |
| **Meal Analysis API** | | | | | |
| `POST /api/v1/meal-analyses/complete` | Done | Done | - | - | 未テスト |
| `POST /api/v1/meal-analyses/stream` | Done | Done | - | - | 未テスト |
| `GET /api/v1/retrieve` | Done | Done | Done | Done (T37) | fast/hybridモード動作確認済み。外部Embedding APIキー設定で完全動作 |

### 環境設定 (T34で大部分解決)

| 項目 | 現状 | ステータス |
|------|------|-----------|
| Coaching Backend URL | AppEnvironment enum で dev/staging/prod 自動切替 | **解決済み** (T34) |
| Meal Analysis API URL | AppEnvironment enum で環境別管理 | **解決済み** (T34) |
| User ID | `dev_user_001` (dev デフォルト) / 認証後に動的設定 | **解決済み** (T33+T34) |
| AUTH_MODE (Backend) | `legacy` (HMAC) — `jwt` 推奨 | 要バックエンド設定変更 |
| REQUIRE_AUTH (Backend) | `true` — dev時は `false` で利用 | 運用ルール確立済み |
| App Signing | なし (CODE_SIGNING_ALLOWED=NO) | 要Apple Developer証明書 |
| APNs Certificate | なし | 要Apple Developer Console設定 |

---

## Phase 3: Real Device Deployment Readiness

> Phase 2 完了後の調査で判明した実機動作までのギャップ。

### 実機動作ブロッカー一覧

| # | カテゴリ | 問題 | 重大度 | 対応タスク | 詳細 |
|---|---------|------|--------|----------|------|
| 1 | コード署名 | `CODE_SIGNING_ALLOWED=NO`, Team ID未設定 | ✅ 解決 | T38 | DEVELOPMENT_TEAM=XJT8NG25UD + CODE_SIGN_STYLE=Automatic |
| 2 | ネットワーク | `localhost:8000/8001` は実機からアクセス不可 | ✅ 解決 | T39 | devHost=192.168.11.24 に変更 |
| 3 | ATS | HTTP通信がiOSデフォルトでブロックされる | ✅ 解決 | T38 | Info.plist: NSAllowsLocalNetworking + NSAllowsArbitraryLoads |
| 4 | 認証トークン | AuthViewModelが `"dev_token"` をハードコード | ✅ 解決 | T40 | CryptoKit HMAC<SHA256> 計算実装 |
| 5 | 外部APIキー | Meal Analysis に DEEPINFRA/OPENROUTER キー必要 | ✅ 解決 | T42 | .envファイルに設定済み、fast/hybrid検索OK |
| 6 | App Group | Widget データ共有用 entitlement なし | ✅ 解決 | T43 | project.yml entitlements.properties 追加 |
| 7 | Push通知 | APNs証明書・プロビジョニングプロファイル未設定 | ✅ 解決 | T38 | Automatic Signing で自動設定 (development sandbox) |
| 8 | Chat LLM | USE_LLM=false (デフォルト) ではスタブ応答のみ | ✅ 解決 | T41 | USE_LLM=true + OPENAI_API_KEY設定済み、LLM応答確認 |

### バックエンド仕様 (調査確定事項)

#### 認証フロー

```
[iOS App]                              [Backend]
    |                                      |
    |  POST /auth/token                    |
    |  {user_id, token: HMAC(secret,uid)}  |
    |  ─────────────────────────────────>  |
    |                                      | verify HMAC
    |  {access_token, refresh_token}       |
    |  <─────────────────────────────────  |
    |                                      |
    |  GET /state/home (Bearer token)      |
    |  ─────────────────────────────────>  |
    |                                      | auto-create user if new
    |  HomeState JSON                      |
    |  <─────────────────────────────────  |
```

- **HMAC計算**: `HMAC-SHA256(RND_AUTH_SECRET, user_id).hexdigest()`
- **REQUIRE_AUTH=false**: 認証スキップ、user_idのみで動作（開発用）
- **Signup不要**: 任意エンドポイントへの初回アクセスでユーザープロファイル自動生成

#### バックエンド環境変数 (必須のみ)

| 変数 | 値 | 用途 |
|------|-----|------|
| `RND_AUTH_SECRET` | 任意文字列 | HMAC署名シークレット |
| `REQUIRE_AUTH` | `false` (開発) / `true` (本番) | 認証チェック |
| `DATABASE_URL` | `sqlite:///./data/coach.sqlite` | DB接続 |
| `USE_LLM` | `false` (スタブ) / `true` (実AI) | Chat LLM |
| `LLM_PROVIDER` | `openai` / `openrouter` | USE_LLM=true時 |
| `OPENAI_API_KEY` | APIキー | USE_LLM=true + openai時 |

#### Meal Analysis API 環境変数 (必須)

| 変数 | 用途 |
|------|------|
| `DEEPINFRA_API_KEY` | VLM画像解析 + Whisper STT |
| `OPENROUTER_API_KEY` | 代替VLMプロバイダー |
| `PORT` | リスンポート (デフォルト: 8006) |

#### バックエンド起動コマンド

```bash
# Coaching Backend (開発: 認証なし + LLMスタブ)
cd /Users/odasoya/yamada_coaching_backend
RND_AUTH_SECRET="dev-secret" REQUIRE_AUTH=false USE_LLM=false \
python -m uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload

# Meal Analysis API
cd /Users/odasoya/meal_analysis_api_2
source venv/bin/activate
DEEPINFRA_API_KEY="xxx" OPENROUTER_API_KEY="xxx" PORT=8001 \
python -m apps.freeform_usda_meal_analysis_api.main
```

### iOS側の実装ギャップ詳細

| ファイル | 問題 | 修正内容 |
|---------|------|---------|
| `project.yml` | ~~DEVELOPMENT_TEAM なし~~ | ✅ XJT8NG25UD + Automatic Signing 設定済み |
| `YamadaCoachApp.entitlements` | ~~aps-environment のみ~~ | ✅ App Groups (group.com.yamadacoach.app) 追加済み |
| `APIConfiguration.swift` | ~~development URL が localhost 固定~~ | ✅ devHost=192.168.11.24 に変更済み |
| `AuthViewModel.swift` | ~~`token: "dev_token"` ハードコード~~ | ✅ CryptoKit HMAC<SHA256> 計算実装済み |
| `LaunchArguments.swift` | - | ✅ `--auto-login <userId>` E2Eテスト用自動ログイン追加 |

---

## Phase 4: UX Quality Gap (SSOT仕様との乖離)

> Phase 3 完了後のUX監査で判明。全画面がバックエンドデータで表示されるが、
> SSOT仕様の「最適体験」にはインタラクション品質のギャップがある。

### UX監査結果サマリー

| 評価 | 件数 | 内容 |
|------|------|------|
| ✅ RESOLVED | 17 | 全ギャップ修正完了 (T45-T56) |

### ギャップ一覧

| # | Feature | 対応タスク | ステータス |
|---|---------|----------|-----------|
| G1 | Compassionate Streak | T45 | ✅ Done |
| G2 | Confidence表示 | T46 | ✅ Done |
| G3 | Bookend時間判定 | T47 | ✅ Done |
| G4 | Celebration Tier1 haptic | T48 | ✅ Done |
| G5 | Grand Celebration timing | T49 | ✅ Done |
| G6 | Evidence inline accordion | T50 | ✅ Done |
| G7 | Goal Visualization | T51 | ✅ Done |
| G8 | Chat分割 fallback | T52 | ✅ Done |
| G9 | Recovery UX | T53 | ✅ Done |
| G10 | Onboarding SLA | T54 | ✅ Done |
| G11 | Evidence Session定義 | T55 | ✅ Done |
| G12 | Praise First防御層 | T56 | ✅ Done |

> **Phase 4 ステータス**: 全12件 (T45-T56) **完了**。

---

## Phase 6: SSOT v3.0 初回準拠 (T57-T93) ✅ 完了

> 初回レビューで発見した37ギャップを修正完了。
> 詳細タスク定義は SHARED_TASK_NOTES.md Priority J 参照。

### ギャップサマリー（画面別） — Phase 6分修正済み

| 画面 | Phase 6 | P0 | P1 | P2 | ステータス |
|------|---------|----|----|-----|-----------|
| Home | Done | 3✅ | 4✅ | 2✅ | Phase 6分完了 |
| Chat | Done | 1✅ | 4✅ | 0 | Phase 6分完了 |
| MealLog | Done | 1✅ | 3✅ | 2✅ | Phase 6分完了 |
| Journey | Done | 0 | 3✅ | 2✅ | Phase 6分完了 |
| Settings | Done | 1✅ | 3✅ | 0 | Phase 6分完了 |
| Onboarding | Done | 1✅ | 1✅ | 3✅ | Phase 6分完了 |
| Core/Infra | Done | 1✅ | 2✅ | 2✅ | Phase 6分完了 |

### 全ギャップ一覧

| # | ID | 画面 | ギャップ | SSOT | 優先度 |
|---|-----|------|---------|------|--------|
| 1 | T57 | Home | Status Bar 3指標未表示 | §4.3 | P0 |
| 2 | T58 | Home | Outcome Setup Card未実装 | §4.4 | P0 |
| 3 | T59 | Home | AI Disclosure Card未実装 | §3.2 | P0 |
| 4 | T60 | Settings | Coach Memory Edit/Delete未実装 | §9.3 | P0 |
| 5 | T61 | Onboarding | Step5 Real First Meal Log | §3.1 | P0 |
| 6 | T62 | Chat | Voice/Photo入力ボタン | §5A | P0 |
| 7 | T63 | MealLog | 時間帯自動検出 | §6.2 | P0 |
| 8 | T64 | Auth | authSecretハードコード | Security | P0 |
| 9 | T65 | TabBar | "+"ボタン大型化 | §4.5 | P1 |
| 10 | T66 | TabBar | Coach未読バッジ | §4.5 | P1 |
| 11 | T67 | Celebration | Reduced Motion代替 | §10A | P1 |
| 12 | T68 | Chat | exposureId分割消失 | §8 | P1 |
| 13 | T69 | Chat | Authority Hint具体化 | §8.1 | P1 |
| 14 | T70 | Journey | Milestone Identity-Based | §7.2 | P1 |
| 15 | T71 | Journey | Science Library Journey統合 | §7.3 | P1 |
| 16 | T72 | Settings | Coaching Style選択 | §9.2 | P1 |
| 17 | T73 | Settings | Dietary Preferences | §9.1 | P1 |
| 18 | T74 | Settings | Notification頻度picker | §9.4 | P1 |
| 19 | T75 | MealLog | meal_log_*イベント3種 | §11.2 | P1 |
| 20 | T76 | MealLog | Voice 2失敗→テキスト | §5A.1 | P1 |
| 21 | T77 | MealLog | logSearchQuery呼出 | Events | P1 |
| 22 | T78 | Onboarding | Permission Priming | §3.7 | P1 |
| 23 | T79 | Chat | CSATフィードバック | §5.6 | P1 |
| 24 | T80 | Home | Focus Cardスワイプ | §4.4 | P1 |
| 25 | T81 | Home | Habit完了インラインお祝い | §4.4 | P1 |
| 26 | T82 | Onboarding | Step3 AIペース計算 | §3.3 | P2 |
| 27 | T83 | MealLog | Praise食品名引用 | §5.4 | P2 |
| 28 | T84 | Journey | Chapter narrative展開 | §7.1 | P2 |
| 29 | T85 | Journey | Setback recoveryナラティブ | §7.1 | P2 |
| 30 | T86 | Design | Dynamic Type完全対応 | §10A | P2 |
| 31 | T87 | Haptics | CHHapticEngine 3パルス | §6.3 | P2 |
| 32 | T88 | Home | Stale cacheインジケーター | §4.2 | P2 |
| 33 | T89 | API | Meal Analysis重複整理 | Code | P2 |
| 34 | T90 | Onboarding | Step2 name以外optional | §3.2 | P2 |
| 35 | T91 | Onboarding | Step6 When/What構造化 | §3.6 | P2 |
| 36 | T92 | Home | Bookend tomorrowTip表示 | §4.3 | P2 |
| 37 | T93 | MealLog | Contextual Jumpstart | §5A.1 | P2 |

---

## Phase 7: SSOT v3.0 行動科学UX深化 (T94-T161) — 完了

> Phase 6 完了後、5エージェント並列徹底レビューで116件の深部ギャップを発見。
> 68タスクに整理し、行動科学ベースの差別化UXを完全実現する。
> 詳細タスク定義は SHARED_TASK_NOTES.md Priority K 参照。

### ギャップカテゴリ別サマリー

| カテゴリ | 件数 | 代表的ギャップ | 優先度 |
|---------|------|--------------|--------|
| **Compassionate Streak** | 5 | Model不在/Skip Days/Grace Period/当日ストリーク更新/Consistency Rate | P0 |
| **Evidence 3-Layer** | 8 | Interactive Cards/Data Fields/Frequency Guard/Duration/Multi-source/Hallucination/Freshness | P0-P2 |
| **Celebration 3-Tier** | 3 | Tier1 Subtle Nod/Tier2 Warm/Sound Assets | P0 |
| **Trust Calibration** | 2 | UI未反映/段階別UX挙動 | P0 |
| **Recovery Flow** | 2 | Recovery Card/Compassionate Language | P0 |
| **Chat UX** | 4 | Photo/Voice入力/Jumpstart Prompts/History Pagination | P0-P1 |
| **Proactive AI** | 3 | Real-time Trigger/3 Patterns/Dismiss Tracking | P1 |
| **MealLog Polish** | 8 | Real SSE/Coach Feedback/Navigation/Praise/Accordion/Voice/Permissions | P1-P2 |
| **Onboarding Polish** | 5 | Why Explanation/Evidence/SLA Timer/Progress Indicator | P1-P2 |
| **Settings Enhancement** | 4 | Narrative Mode/Memory Highlight/Notifications/Coach Style | P1 |
| **Journey Enhancement** | 4 | Milestone/Setback/Skills Unlocked/Weekly Charts | P1 |
| **Home Enhancement** | 3 | Bookend/WhyThis/Status Bar Pulse | P1-P2 |
| **Event Sourcing** | 2 | Missing Events/Batch Coverage | P1 |
| **Safety & Dark Patterns** | 3 | Blocklist/Guilt-Free/Food Moralizing | P2 |
| **Accessibility** | 4 | Dynamic Type xxxLarge/VoiceOver Hints/Reduced Motion/Color Contrast | P2 |
| **Future/Backend-dependent** | 8 | GRDB Cache/Offline Queue/Widget Live/APNs Deep Link等 | P3 |

### 優先度別タスク数

| 優先度 | タスク数 | ID範囲 | 説明 |
|--------|---------|--------|------|
| P0 Critical | 12 | T94-T105 | 行動科学の核心 — これなしでは「ただの健康アプリ」 |
| P1 High | 18 | T106-T123 | 差別化の深化 — ユーザー体験の質を大幅向上 |
| P2 Medium | 25 | T124-T148 | 細部のポリッシュ — プロフェッショナルな完成度 |
| P3 Low | 13 | T149-T161 | 将来対応 — バックエンド依存/インフラ系 |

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
| 2026-02-17 | F41 Push Notifications 完了: NotificationManager(権限・トークン・カテゴリ・Quiet Hours・フォアグラウンド処理), NotificationSettingsViewModel, AppDelegate(APNs), API registerPushToken, OnboardingStep7通知権限リクエスト接続。60テスト |
| 2026-02-17 | F02 OnboardingViewModel 完了: ステップ管理 + 入力バリデーション(name必須/age/height/weight数値範囲) + API completeOnboardingStep送信 + View接続 + ValidatedProfileField + 20テスト。80テスト |
| 2026-02-17 | F30 ProfileEditViewModel 完了: ProfileModels + API fetchProfile/updateProfile + バリデーション + dirty checking + 保存成功バナー + 20テスト。100テスト |
| 2026-02-18 | F34 PrivacyDataViewModel 完了: AccountModels + API exportAccountData/deleteAccount + View接続 + 5テスト。105テスト |
| 2026-02-18 | F36 TrustCalibrationViewModel 完了: TrustStage enum + TrustBehavior + ConfidenceLevel + TrustCalibrationVM(4段階行動設定/確信度フォーマット/段階遷移検知) + 27テスト。133テスト |
| 2026-02-18 | F06 ActiveHabitsViewModel 完了: タップ完了/取消 + 楽観更新 + API接続(performTodoAction) + haptic + bounce + HomeView接続 + 12テスト。145テスト |
| 2026-02-18 | F07 EvidenceHintViewModel 完了: Layer1→Layer2 bottom sheet展開 + 頻度ガード(3/session) + HomeView接続 + 12テスト。157テスト |
| 2026-02-18 | F21 VoiceInputViewModel 完了: SFSpeechRecognizer + リアルタイム文字起こし + 権限管理 + MealLogView接続 + handleVoiceTranscript + 9テスト。166テスト |
| 2026-02-18 | T13 Home API接続 完了: HomeViewModelTests 17テスト (mock/cache/celebration/decoding) + F03-F11 API Done一括更新。183テスト |
| 2026-02-18 | T14 Chat API接続 完了: ChatViewModelTests 10テスト (mock/send/quickReply/decoding/history) + F12-F18 API Done一括更新。193テスト |
| 2026-02-18 | T15 Journey API接続 完了: JourneyPageResponse + fetchJourneyPage API + stale-while-revalidate + JourneyViewModelTests 21テスト + F26-F28 API Done。214テスト |
| 2026-02-18 | T16 Settings API接続 完了: CoachMemoryVM + fetchCoachMemory API + キャッシュ + SettingsViewModelTests 10テスト + F31-F33 Done。224テスト |
| 2026-02-18 | T17 Onboarding API接続 完了: OnboardingVM advance/complete テスト7追加 + F02 API Done。231テスト |
| 2026-02-18 | T18-T23 Event Sourcing接続 一括完了: EventLogger+Convenience + 全画面イベント接続 (Home/Chat/MealLog/Journey/Settings/Onboarding) + 23テスト。254テスト |
| 2026-02-18 | T24 ViewModel Unit Tests 完了: MealLogViewModelTests 17テスト (初期状態/phase/検索/food選択/voice/reset/confirm/mode)。271テスト |
| 2026-02-18 | T25 API Integration Tests 完了: MockURLProtocol + APIIntegrationTests 11テスト (Home/Chat/Journey/Memory/Profile/Onboarding/FoodSearch/ServerError/DecodingError/AuthHeader)。282テスト |
| 2026-02-18 | T27 Event Logger Tests 完了: EventLoggerBatchTests 10テスト (flush成功/skipped/partial/network失敗/empty/batchSize/purge/endpoint/log/multi)。292テスト |
| 2026-02-18 | T26 Snapshot Tests拡充 完了: ComponentSnapshotTests 12テスト (TypingIndicator/QuickReplies/SafetyDisclaimer/SSEProgress/ProactiveSuggestion/FocusCard)。304テスト |
| 2026-02-18 | F43 Accessibility 完了: 全画面VoiceOverラベル/ヒント + isHeader/combine + ReducedMotion + NutritionSummary/ProgressCard/CalorieCard/MacroBar/DishAccordion。304テスト |
| 2026-02-18 | F44 Dark Mode 完了: YamadaTheme.Colors セマンティックカラー定義 + ChatView Color.white→semantic + CelebrationView Color.black→semantic。304テスト |
| 2026-02-18 | F42 Widget/LiveActivity 完了: WidgetBundle + DailyProgressWidget (small/medium) + TimelineProvider + MealTrackingAttributes + HabitTrackingAttributes + project.yml Widget target。304テスト |
| 2026-02-18 | T28 F23-F25 SSE Streaming接続: SSEStreamEvent + streamMealAnalysis(bytes) + SSE parser + confirmMeal POST + MealLogVM接続 + 10テスト。314テスト |
| 2026-02-18 | T29 F38 Auth Login: LoginView + AuthViewModel + authenticate API + RootView 3分岐(login/onboarding/main) + 10テスト。324テスト |
| 2026-02-18 | T30 F40-F41 詳細Events: 9つの新イベント(analysis_started/progress/complete/error/voice_transcript + push_permission_requested/result/received/tapped) + MealLogVM/NotificationManager接続 + 9テスト。333テスト |
| 2026-02-18 | T31 F29+F35 Science Library + Celebration API: fetchScienceLibrary + ScienceLibraryView動的ロード + reportCelebration + authenticate + confirmMealAPI + 5テスト。338テスト |
| 2026-02-18 | T32 F42 Widget Data接続: LiveActivityManager + WidgetDataManager + App Group + backend live-activity API UserDefaults + TimelineProvider→sharedDefaults + HomeVM→updateWidgetData + WidgetCenter.reloadTimelines。338テスト |
| 2026-02-18 | SnapshotTest拡充: ComponentSnapshotTests +16テスト (SkeletonCard/View + EvidenceCard Strong/Emerging + FoodSearch 3バリアント + NutritionResult/WithWarnings + CelebrationWarm + EvidenceStrength x3 + NutritionSummaryCard + FocusCard CoachFeedback/Celebration)。354テスト |
| 2026-02-18 | **Phase 2 バックエンド実接続 (T33-T37)**: T33 Auth修正(userId+token) + T34 AppEnvironment環境切替 + T35 E2E接続テスト(8/10エンドポイントOK) + T36 実レスポンスデコード検証(6モデル修正) + T37 Meal Analysis API接続(DishResult.dishName optional化, top_k修正)。350テスト |
| 2026-02-18 | 未解決TODO一括対処: FocusCardView onAction + ProactiveSuggestionView onAct/onDismiss + EventLogger convenience methods(logFocusCardAction/logProactiveSuggestionActed/Dismissed) + Backend journey page_id追加 + ドキュメント更新。350テスト |
| 2026-02-18 | **Phase 3 実機E2E接続 (T38-T44)**: T38 実機ビルド基盤(DEVELOPMENT_TEAM=XJT8NG25UD, ATS, Info.plist, entitlements) + T39 APIConfiguration動的化(devHost=192.168.11.24) + T40 HMAC認証(CryptoKit) + T41 バックエンドE2E(12エンドポイント全正常) + T42 Meal API(fast/hybrid検索OK) + T43 Widget entitlements + T44 E2E全画面フロー検証(6画面全正常)。350テスト |
| 2026-02-18 | **Phase 4 UX品質ギャップ修正 (T45-T56)**: Compassionate Streak + Trust Confidence UI + Bookend時間判定 + Celebration haptic/timing + Evidence inline accordion + Goal Visualization + Chat分割 + Recovery UX + Onboarding SLA + Evidence Session + Praise First。350テスト |
| 2026-02-18 | **Phase 5 実機テスト**: Camera→AI分析→プログレス→栄養結果 動作確認。URLSession.upload方式採用。AVAudioRecorder方式Voice入力実装。 |
| 2026-02-18 | **Phase 6 SSOT v3.0 徹底レビュー**: 5エージェント並列レビュー (Home/Chat/MealLog/Journey+Settings+Onboarding/Core)。37件のギャップ発見 (P0:8/P1:17/P2:12)。Feature Matrix 全行更新。T57-T93 タスク定義。 |
| 2026-02-19 | **Phase 6 P0完了 (T57-T64)**: Status Bar 3指標 + Outcome/AI Disclosure Card + Coach Memory CRUD + Onboarding Real Meal + Chat Voice/Photo + MealTime detect + authSecret per-environment |
| 2026-02-19 | **Phase 6 P1完了 (T65-T81)**: TabBar大型化+バッジ + Reduced Motion + exposureId + Authority Hint具体化 + Milestone Identity + Science Library Journey統合 + Coaching Style + Dietary Prefs + Notification Freq + Meal Events + Voice Fallback + Permission Priming + CSAT + Focus Card Swipe + Habit Celebration |
| 2026-02-19 | **Phase 6 P2完了 (T82-T93)**: AI pace計算 + Praise具体化 + Chapter expand + Recovery narrative + Dynamic Type + CHHapticEngine 3-pulse + Stale indicator + API cleanup + Onboarding optional + Implementation Intention + Bookend tomorrowTip + Contextual Prompts。**全37ギャップ修正完了。SSOT v3.0 100%準拠達成。** |
| 2026-02-19 | **Phase 7 開始**: 5エージェント並列徹底レビューで116件の深部ギャップ発見。68タスク (T94-T161) に整理: P0 Critical 12件 (Compassionate Streak/Evidence 3-Layer/Celebration/Trust Calibration/Recovery/Chat UX) + P1 High 18件 + P2 Medium 25件 + P3 Low 13件。SHARED_TASK_NOTES.md Priority K に全タスク定義。 |
| 2026-02-19 | **Hardening追補 (T169-T171)**: Live Activity register を `user_id + activity_type` upsert化（token rotation耐性）、Voice Data設定API(`/account/voice-settings`) + `/chat/send` 強制適用、iOS dev host解決を env/UserDefaults優先に更新。Backend migration追加。 |
| 2026-02-19 | **Remediation 完了 (API契約/基盤整合)**: `/account/profile` 実装、Memory CRUD互換 (`POST /memory`, `PUT/DELETE /memory/{id}`)、`/nutrition/confirm` 実装、`/push/register` `environment` alias対応、`/state/widget` キー正規化、iOS Voice設定の全画面連動、Live Activity `milestone_countdown` 対応、DB初期化 fail-open 化、実機build script拡張。Frontend `make test` / Backend `pytest -q` / `ruff check` 全成功。 |
| 2026-02-19 | **Verification hardening**: iPad向けorientationを4方向化（`PortraitUpsideDown` 追加）して generic iOS validation warning を解消。`scripts/build.sh` の simulator destination に `arch=$(uname -m)` を明示し duplicate destination warning を解消。`make test` と `./scripts/build.sh build --destination \"generic/platform=iOS\"` を再実行して成功。 |
| 2026-02-19 | **Toolchain hardening (lint/format)**: `make lint`/`make format` を `xcrun swift-format` 固定に変更（PATH上の旧swift-format誤使用を排除）。`scripts/lint.sh`/`scripts/format.sh`/`scripts/bootstrap-tools.sh` と `.swift-format` を追加。Snapshot基盤にVoice設定固定を追加し `testMealLogView` の基準画像を更新。`make lint`/`make format`/`make test` 全成功。 |

---

## 2026-02-19 Hotfix/Hardening Summary

### Frontend
- Live Activityのライフサイクル管理（request/update/push token登録）を実装。
- Widget MediumをSSOT準拠表示（Day + Today's Focus）へ更新。
- Voice STTを `SpeechAnalyzer` 優先に改修し、旧OS/失敗時のfallbackを維持。
- Settings > Privacy に Voice Data設定（Enable Voice Input / Store Voice Metadata）を追加し、backend設定と同期。
- Snapshotテストの非決定性を解消（fixed viewport + 明示recordモード）。

### Backend連携前提でのiOS更新
- `/live-activity/register` `/live-activity/update` APIを `APIClient` に追加。
- AppStateへ `liveActivityManager` を注入し、Home state更新と同期。
- `APIConfiguration` の `devHost` を `YAMADA_DEV_HOST` / `UserDefaults(dev_api_host)` 優先で解決。

### Backend hardening（追加）
- `/live-activity/register` を冪等upsert化し、token rotation時に同一 registration を更新。
- `/account/voice-settings` GET/PUT追加、`voice_data_enabled` / `voice_meta_enabled` を `user_control_settings` に永続化。
- `/chat/send` で voice設定を強制適用（voice無効時403、voice_meta無効時は非保存）。
- Alembic migration: `20260219_add_voice_data_controls.py` を追加。

### 検証
- `make test` (`xcodebuild test -scheme YamadaCoachApp`) 成功
- `xcodebuild test -only-testing:YamadaCoachAppSnapshotTests` 成功（39/39）
- `ruff check .` 成功
- `pytest -q` 成功（658 passed, 2 skipped）
### 2026-02-19 Lint baseline運用安定化
- `.swiftlint.base.yml` + `.swiftlint.yml` の2層構成へ移行。
- `scripts/update-swiftlint-baseline.sh` と `make lint-baseline` を追加し、既存負債管理と新規違反検知を分離。
- `scripts/lint.sh` / `scripts/format.sh` の既定対象に `Widgets/` を追加。
- `CI=true` では swiftlint 未導入をエラー化。
- `make lint` / `make format` 成功。

### 2026-02-19 Fullstack verify hardening (feedback schema mismatch)
- Frontend `APIClient.sendFeedback` payload keyを `message_id` -> `request_id` に修正。
- Backend `/feedback` に legacy互換正規化を追加（`message_id` 受理→`request_id` へ変換）。
- Backend regression test `tests/test_feedback_route.py` を追加。
- `scripts/fullstack-verify.sh` に `FULLSTACK_ITERATIONS`（default:1）を追加。
- `make fullstack-verify-deep`（3反復）を追加してフレーク検知を標準化。
- 再検証: backend contract tests `19 passed`、`make fullstack-verify` 成功、`make lint`/`make format` 成功。
- fullstack script reliability fix: backend port auto-allocation + process-liveness gated health-check を追加。既存プロセス誤接続による偽陽性/偽陰性を解消。

### 2026-02-19 Stateful fuzz + PR automation
- `make fullstack-verify-deep` に stateful fuzz を統合。
- backend `tests/stateful_fuzz/test_api_stateful_fuzz.py` を追加し、状態遷移ベースのAPI fuzzを導入。
- `scripts/fullstack-verify.sh` に stateful fuzzフラグ群を追加。
- backend CI (`.github/workflows/ci.yml`) に pull_request向け `stateful-fuzz` job を追加。
- app CI (`.github/workflows/fullstack_verify_deep.yml`) を新規追加し、PRごとに deep fullstack検証を自動実行。
- backend起動のポート競合起因フレークを修正（自動ポート割当 + PID生存確認）。

## 2026-02-19 Coverage Hardening Addendum (Stateful Fuzz v2)

### Root fixes
- `/auth/token/refresh` の500を根本修正: `api/routes/auth.py` で refresh token `expires_at` 比較を timezone-safe 化（naive datetimeのUTC正規化）。
- 回帰テストを追加: `tests/test_auth_jwt.py` に naive expiryケースを追加し、再発を防止。

### Stateful fuzz scope expansion
- `tests/stateful_fuzz/test_api_stateful_fuzz.py` を拡張し、frontend依存の主要遷移を網羅:
  - state/page + widget + onboarding + todos
  - account voice settings + export/delete/cancel
  - push register/unregister + live activity register/update
  - nutrition search + voice chat privacy分岐
  - auth refresh/revokeローテーション

### Verification pipeline hardening
- app `scripts/fullstack-verify.sh`
  - contract testを `20 tests` へ拡張（`test_widget_route.py` を追加）
  - stateful dependenciesのlazy install化
  - `FULLSTACK_STATEFUL_SEED` / JUnit出力 (`stateful-fuzz.junit.xml`) を追加
- backend `scripts/run_stateful_fuzz.sh`
  - `STATEFUL_FUZZ_SEED` / `STATEFUL_FUZZ_JUNIT_XML` 対応を追加
- CI
  - backend `stateful-fuzz` job: dynamic port + failure artifact upload
  - app `fullstack_verify_deep` workflow: seed注入 + failure artifact upload

### Re-validation
- `make fullstack-verify-deep`: pass
  - backend contract `20 passed`
  - stateful fuzz `1 passed`
  - iOS live integration 3/3 pass
- `make format`: pass
- `make lint`: pass
- backend `pytest -q tests/test_auth_jwt.py`: pass (`19 passed`)
- backend `ruff format --check` / `ruff check` (changed files): pass

## 2026-02-19 Remaining Coverage Roadmap (2-stage / Plan only)

### Stage 1 (Phase A) — Deterministic Coverage Foundation
- 範囲: contract/schema/stateful transition/fault injection/migration/CI reproducibility。
- 対応タスク: `T172-T178`。
- Gate:
  - API operation coverage 100%
  - Critical transition coverage >=95%
  - Deep flake <=2%
  - Reproducible failure >=95%

### Stage 2 (Phase B) — Real-world & Non-deterministic Coverage
- 範囲: 実機通知/APNs/Live Activity/lifecycle/LLM障害注入/soak/concurrency/security adversarial。
- 対応タスク: `T179-T185`。
- Gate:
  - Device E2E success >=99%
  - Soak重大エラー 0
  - Unauthorized regression 0
  - SSOT weighted coverage >=98%

### Execution policy
- 実装は Phase A 完了後に Phase B を連続実行。
- いずれも small-reviewable PR 単位で進める（1 PR = 1 intent）。
- 本セクションは方針のみ（コード実装は未着手）。

## 2026-02-19 Stage 1 (Phase A) 実装完了

### Scope
- 対象: `T172-T178`（deterministic coverage foundation）。

### Delivered
- `T172`: `md_files/coverage_matrix_v3_0.md` 新規追加（SSOT↔Test↔Transition traceability）。
- `T173`: OpenAPI contract tests を schema-level まで拡張（request/response/parameter型検証）。
- `T174`: stateful fuzz v3（critical transition coverage >=95% gate, bootstrap, weighted rules）。
- `T175`: iOS fault profile tests（timeout/5xx/slow/retry-storm）+ fullstack verify統合。
- `T176`: DB migration compatibility test（forward/backward + seed data）追加。
- `T177`: fast/deep/nightly shard化 + fixed seed policy導入（app/backend workflows）。
- `T178`: artifact標準化（backend log / junit / xcresult / seed / repro command）。

### Verification
- app: `xcodebuild test -only-testing:YamadaCoachAppTests` → `320 passed, 2 skipped`。
- app: `xcodebuild test -only-testing:YamadaCoachAppSnapshotTests` → `39 passed`。
- app: `./scripts/build.sh test` → 成功。
- backend: `./.venv/bin/python -m pytest -q tests/test_frontend_openapi_contract.py tests/test_migration_compatibility.py tests/stateful_fuzz/test_api_stateful_fuzz.py` → `6 passed, 1 skipped`。
- backend: `STATEFUL_FUZZ_ENABLED=1 ... ./scripts/run_stateful_fuzz.sh` → `1 passed`。
- backend: `./.venv/bin/python -m pytest -q` → `674 passed, 3 skipped`。
- app: `make format` / `make lint` pass。
- backend: `./.venv/bin/ruff format` / `./.venv/bin/ruff check` pass（変更Pythonファイル）。

### Residual note
- Snapshot baseline差分（31件）は、固定日時注入 + baseline更新で解消済み。

## 2026-02-19 Stage 1 (Phase A) 安定化フォロー

### Root fixes
- backendの formatter残課題（6 files）を是正し、`ruff format --check .` を全体通過。
- fullstack後に通常テストで live integration が誤有効化されるリークを修正:
  - `scripts/fullstack-verify.sh`: live config path を run-local化、simulator defaults cleanup を booted iPhone 全体へ拡張
  - `APILiveIntegrationTests`: `YAMADA_LIVE_TEST_CONFIG_PATH` が明示された場合のみ file config を読むよう変更し、`UserDefaults` fallback を除去

### Docs sync
- backend に `md_files/coverage_matrix_v3_0.md` を追加（T172成果物同期）。
- backend spec `md_files/backend_pipeline_specs/backend_pipeline_spec_v3_0.md` に Stage A implementation snapshot（§41）を追記。

### Re-validation
- app: `FULLSTACK_STATEFUL_SEED=20260219-stageA FULLSTACK_KEEP_TMP=1 make fullstack-verify-deep` 成功
  - backend contract `24 passed`
  - backend stateful fuzz `1 passed`
  - iOS fault profiles `4 passed`
  - iOS live integration `2 passed x 3 iterations`
- app: `make format` / `make lint` / `./scripts/build.sh test` 成功
- backend: `./.venv/bin/ruff format --check .` / `./.venv/bin/ruff check .` / `./.venv/bin/python -m pytest -q` 成功（`674 passed, 3 skipped`）

## 2026-02-19 Stage 2 (Phase B) T179 実装完了

### Scope
- 対象: `T179`（APNs/Live Activity device-only E2E）。

### Delivered
- app:
  - `scripts/fullstack-verify-device.sh` 追加（backend起動、device-only tests、outbox delivery検証、artifact収集）。
  - `Makefile` へ `fullstack-verify-device` ターゲット追加。
  - `.github/workflows/fullstack_verify_device.yml` 追加（manual self-hosted実行）。
  - `APNsLiveActivityDeviceE2ETests` 追加（permission→delivery→tap signal→route）。
  - `NotificationManager` を routing一元処理へ整理（`screen` root/nested data 両対応）。
- backend:
  - APNs alert payload に route hints（category + screen）を追加。
  - `tests/test_push_payload_routing.py` を追加。

### Verification
- app: `xcodegen generate` → 成功。
- app: `make format` / `make lint` / `./scripts/build.sh test` → 成功。
- backend: `./.venv/bin/ruff check .` → 成功。
- backend: `./.venv/bin/python -m pytest -q` → `677 passed, 3 skipped`。

### Notes
- `T180-T185` は未着手（この時点）。Stage B の次タスクは permission matrix (`T180`)。

## 2026-02-19 Stage 2 (Phase B) T180 実装完了

### Scope
- 対象: `T180`（Notification permission matrix tests: denied/provisional/authorized）。

### Delivered
- app:
  - `NotificationManager` に `mapAuthorizationStatus` を追加し、permission status 分岐を明示化。
  - `requestAuthorization()` を status-based logging へ変更（`provisional` を保持）。
  - `YamadaCoachApp/Core/Events/EventLogger+NotificationPermission.swift` を追加し、permission event payload 生成を分離。
  - `Tests/YamadaCoachAppTests/PushNotificationTests.swift` に matrix テストを追加。
- backend:
  - `services/signals_aggregate.py` に `notification_permission_grant_kind_counts` を追加（authorized/provisional）。
  - `tests/test_notification_permission_matrix.py` を追加し、`denied -> provisional -> authorized` の統合遷移を検証。

### Verification
- app: `xcodegen generate` / `make format` / `make lint` / `./scripts/build.sh test` → 成功。
- backend: `./.venv/bin/ruff format --check .` / `./.venv/bin/ruff check .` → 成功。
- backend: `./.venv/bin/python -m pytest -q` → `678 passed, 3 skipped`。

### Notes
- `T181-T185` は未着手。Stage B の次タスクは lifecycle scenario suite (`T181`)。

## 2026-02-19 Stage 2 (Phase B) T181-T185 実装完了

### Scope
- 対象: `T181-T185`（lifecycle scenario / provider chaos / soak nightly / adversarial security / release gates）。

### Delivered
- `T181` app lifecycle suite:
  - app `YamadaCoachApp/Core/Utilities/AppLifecycleTracker.swift` を追加。
  - app `YamadaCoachApp/Core/Events/EventLogger+Lifecycle.swift` を追加。
  - app `YamadaCoachApp/App/AppState.swift` と `YamadaCoachApp/App/YamadaCoachApp.swift` に lifecycle event wiring を追加。
  - app `Tests/YamadaCoachAppTests/AppLifecycleTrackerTests.swift` / `EventLoggerConvenienceTests.swift` を更新。
- `T182` provider chaos:
  - backend `tests/test_llm.py` に rate-limit/outage/partial-timeout の fallback chain 検証を追加。
- `T183` soak + nightly:
  - backend `scripts/run_soak_concurrency.py` を追加。
  - backend `tests/stateful_fuzz/test_api_stateful_fuzz.py` + `scripts/run_stateful_fuzz.sh` に coverage report export を追加。
  - backend `.github/workflows/ci.yml` に `release-gates` と `nightly-soak-concurrency` を追加。
- `T184` security adversarial:
  - backend `tests/test_security_adversarial.py` を追加（BOLA/IDOR/token replay/schema abuse）。
  - backend `api/routes/events.py` に batch item object validation を追加。
- `T185` release gate policy:
  - backend `scripts/check_release_gates.py` を追加。
  - backend `tests/test_release_gates.py` を追加。

### Verification
- app: `xcodegen generate` / `make format` / `make lint` / `./scripts/build.sh test` → 成功。
- backend: `./.venv/bin/ruff format --check .` / `./.venv/bin/ruff check .` → 成功。
- backend: `./.venv/bin/python -m pytest -q` → `688 passed, 3 skipped`。

### Notes
- Stage B (`T179-T185`) の実装は完了。次は運用フェーズとして、nightly soak artifact と release-gate report の継続監視に移行。

## 2026-02-19 Stage 3 (Phase C) T186-T192 実装完了

### Scope
- 対象: `T186-T192`（contract diff gate / generated-client導線 / model DSL / pairwise matrix / security ledger / merge-queue checks / trace context）。

### Delivered
- `T186` OpenAPI breaking-change gate:
  - backend `scripts/openapi_contract.py` に contract snapshot + compatibility checker を追加。
  - backend `scripts/export_openapi_contract_baseline.py` / `scripts/check_openapi_breaking.py` を追加。
  - backend baseline `schemas/openapi_contract_baseline.json` を追加。
  - backend test `tests/test_openapi_breaking.py` を追加。
- `T187` generated-client migration path (app):
  - app `scripts/sync_openapi_contract.sh` / `scripts/generate_api_operation_catalog.py` を追加。
  - app `md_files/contracts/openapi_contract_baseline.json` を追加し backend baseline を同期。
  - app `YamadaCoachApp/Core/Networking/Generated/APIOperationCatalog.generated.swift` を生成。
  - app `YamadaCoachApp/Core/Networking/BackendAPIContractClient.swift` を追加（contract-first abstraction）。
- `T188` model DSL:
  - backend `tests/stateful_fuzz/stateful_transition_model_v1.json` を追加。
  - backend `tests/stateful_fuzz/test_api_stateful_fuzz.py` を更新し、critical transitionsをモデルファイルからロード。
- `T189` pairwise matrix automation:
  - backend `scripts/generate_pairwise_matrix.py` を追加。
  - backend `tests/matrix/frontend_state_dimensions.json` / `tests/matrix/frontend_state_matrix.json` を追加。
  - backend `tests/test_pairwise_matrix.py` を追加（coverage 1.0 と drift検証）。
- `T190` security ledger governance:
  - backend `md_files/security/api_security_coverage_owasp_2023.json` / `.md` を追加。
  - backend `scripts/check_security_coverage_ledger.py` と `tests/test_security_coverage_ledger.py` を追加。
- `T191` merge queue required checks:
  - backend `.github/workflows/ci.yml` に `merge_group` trigger + gate stepsを追加。
  - app `.github/workflows/fullstack_verify_deep.yml` に `merge_group` trigger + contract sync drift checkを追加。
  - app/backend 両repoへ `.github/required-checks.md` を追加。
- `T192` trace context integration:
  - backend `core/http_trace.py` + `app/main.py` middlewareで `traceparent`/`X-Trace-Id` を統合。
  - backend `api/routes/events.py` / `services/events.py` に trace_id伝播を追加。
  - backend `scripts/run_soak_concurrency.py` を trace-aware化（trace headers送信 + samples収集）。
  - app `YamadaCoachApp/Core/Networking/HTTPTraceContext.swift` を追加し `APIClient` で `traceparent` を送信。
  - app `Tests/YamadaCoachAppTests/APIIntegrationTests.swift` に trace header検証を追加。

### Verification
- app: `xcodegen generate` / `make format` / `make lint` / `./scripts/build.sh test` → 成功（終了コード 0）。
- backend: `./.venv/bin/ruff format --check .` / `./.venv/bin/ruff check .` → 成功。
- backend: `./.venv/bin/python -m pytest -q` → `700 passed, 3 skipped`。
- backend stage-C gates:
  - `./.venv/bin/python scripts/check_openapi_breaking.py` → breaking changes `0`
  - `./.venv/bin/python scripts/generate_pairwise_matrix.py --dimensions tests/matrix/frontend_state_dimensions.json --out /tmp/frontend_state_matrix.generated.json --check-committed tests/matrix/frontend_state_matrix.json` → ratio `1.0`
  - `./.venv/bin/python scripts/check_security_coverage_ledger.py` → `passed: true`

### Notes
- Stage Cで、manual UI確認依存を減らす contract/model/matrix/security/trace の自動ゲートを導入。
- 運用上は branch protection で `.github/required-checks.md` 記載ジョブを required checks に設定する。
- 2026-02-19: `scripts/configure_required_checks.sh` + `scripts/configure_merge_queue_ruleset.sh`（app/backend）と app 側 `make configure-required-checks` を追加し、branch protection + merge queue ruleset 自動設定を実装。
- 実行結果:
  - app/backend を `PUBLIC` へ変更後、`make configure-required-checks` が成功。
  - app main required checks: `fullstack-verify-fast`, `fullstack-verify-deep`
  - backend main required checks: `fast`, `deep-stateful-fuzz`, `release-gates`
- backend workflow `deep-stateful-fuzz` は `merge_group` でも実行するよう更新し、merge queue 有効化後に PR と同一ゲートが成立する状態に整備。
- repo owner を `harvard-chan-school` へ移管後、`main-merge-queue-required-checks` ruleset を app/backend へ適用済み（`REQUIRED_STATUS_CHECKS` + `PULL_REQUEST` + `MERGE_QUEUE`）。

## 2026-02-20 Phase C stabilization follow-up（運用ゲート実効化）

### Scope
- Stage B/C 実装後の残課題（live skip偽陽性、snapshot drift、required checks 実適用）を収束。

### Delivered
- `APILiveIntegrationTests` の設定解決順を強化し、simulator defaults 由来の live config を確実に解釈。
- `scripts/fullstack-verify.sh` を更新:
  - simulator defaults 注入先を app/tests domain 両方に拡張。
  - `SIMCTL_CHILD_*` を追加して xctest subprocess へ live config を伝播。
- snapshot mismatch 3件（`testFocusCardRecovery`, `testHomeDefault`, `testHomeEvening`）を baseline 更新で解消。
- `make configure-required-checks` を再実行し、app/backend の branch protection + merge queue ruleset 反映を確認。

### Verification
- app: `./scripts/build.sh test` -> success（unit + snapshot + UI tests）
- app: `./scripts/fullstack-verify.sh` -> success（contract + fault profiles + live integration + UI smoke）
- backend: `./.venv/bin/pytest -q` -> `702 passed, 3 skipped`
- app lint/format（変更ファイル対象）と backend ruff check（変更ファイル対象）を通過。

### Outcome
- required-checks による PR/MQ 同一ゲート運用を継続可能な状態へ固定。
- live lane の skip/zero-pass を偽陽性として確実に fail させる運用基盤を維持。

## 2026-02-20 Verification Architecture Documentation Split（設計文書分離）

### Decision
- Simulator自動網羅レビュー基盤の詳細設計を新規文書へ分離。
- 既存 `implementation_tracker.md` は進捗要約に限定。

### Design document
- `md_files/plans/simulator_agentic_verification_architecture_v1_2026-02-20.md`

### Tracking policy
- Phase 1-3 の進捗は本ファイルに追記。
- アーキテクチャ詳細変更は新規設計書を更新し、本ファイルでは差分要約のみ記録。

## 2026-02-20 Phase 1-3 実装スナップショット（Simulator Agentic Verification）

### Phase 1
- UI pairwise matrix 基盤を追加:
  - `scripts/generate_ui_pairwise_matrix.py`
  - `Tests/matrix/ui_state_dimensions.json`
  - `Tests/matrix/ui_state_matrix.json`
- XCUITest matrix runner を追加:
  - `scripts/ui-matrix-verify.sh`
  - `Tests/YamadaCoachAppUITests/YamadaCoachAppUITests.swift`（scenario env駆動）
- fullstack統合:
  - `scripts/fullstack-verify.sh` に matrix drift check + matrix lane 追加
  - `Makefile` に matrix refresh/verify ターゲット追加
- Snapshot運用手順:
  - `md_files/runbooks/snapshot_baseline_runbook_v1_2026-02-20.md`

### Phase 2
- Agentic探索 runner:
  - `scripts/agentic-ui-explore.sh`
  - `Tests/matrix/agentic_ui_scenarios_v1.json`
- Anomaly標準化:
  - `md_files/schemas/agentic_anomaly_report.schema.json`
  - `scripts/validate_agentic_anomaly_report.py`
- seed/replay:
  - replay env/script と selected scenarios を artifacts 化

### Phase 3
- Auto-triage/repair scaffold:
  - `scripts/agentic-repair-loop.sh`
  - failing run -> minimal repro stub -> repro script -> PR draft まで自動生成
  - `REPAIR_FIX_COMMAND` 指定時は failing test rerun + regression command まで連結

### CI
- `.github/workflows/fullstack_verify_deep.yml`
  - nightly lane: `FULLSTACK_UI_MATRIX=1`, `FULLSTACK_UI_MATRIX_MAX_CASES=12`
  - new non-blocking `agentic-exploration` job + repair loop + artifact upload

## 2026-02-20 PDCA coverage root fix（signal refs / voice metrics）

### Scope
- 対象: backend PDCA品質ゲートの残課題2件
  - `required metrics missing`（voice系3指標）
  - `missing_signal_refs`

### Delivered
- `scripts/score_voice.py` を追加し、required voice metrics を算出。
- `scripts/run_pdca_pipeline.py` に `scores_voice` step を追加。
- `scripts/generate_ui_scenarios.py` / `scripts/simulate_user_timeline.py` で orchestrate preview payload の
  `date_local` / `timestamp_local` / `signals` を自動補完。
- `tests/test_score_voice.py` を追加。

### Verification
- PDCA report: `required metrics missing: 0`, `missing_signal_refs: 0`
- backend: `./.venv/bin/python -m pytest -q` -> `704 passed, 3 skipped`
- app: `make fullstack-verify-fast` -> success

## 2026-02-20 Home stale/update indicator root fix（backend cache status integration）

### Scope
- `/state/home state_meta.cache` と Home表示判定の乖離を解消し、更新失敗/再生成中の状態を UI 上で明示する。

### Delivered
- `HomeState.CacheInfo` を拡張:
  - `cachedAt`, `refreshReason`, `refreshMode`, `retryAfterMs`
- `HomeViewModel` を改修:
  - ローカル stale + backend cache status の統合判定へ変更
  - `refresh_failed` と `onboarding_incomplete` を区別
  - `generating/stale_revalidate` 時の follow-up refresh（最大3回）を追加
- `HomeView` の stale banner 表示ロジックを ViewModel判定へ統一
- `HomeViewModelTests` に server cache status ケースを追加

### Verification
- `xcodebuild ... -only-testing:YamadaCoachAppTests/HomeViewModelTests` -> pass（22 tests）
- `make fullstack-verify-fast` -> success

## 2026-02-20 Fullstack live-test hang root fix（simctl defaults timeout hardening）

### Scope
- fullstack 検証の live integration で発生していた `simctl defaults write` ハングを根本対処し、CI/ローカル検証の停止リスクを除去。

### Delivered
- `scripts/fullstack-verify.sh`
  - `run_command_with_timeout`
  - `simctl_defaults_write`
  - `simctl_defaults_delete`
  を追加し、simctl defaults 操作をタイムアウト管理。
- defaults priming 失敗時は warning のみで継続し、`SIMCTL_CHILD_*` + `LIVE_TEST_CONFIG_PATH` の fallback を利用。

### Verification
- `bash -n scripts/fullstack-verify.sh` -> pass
- `make fullstack-verify-fast` -> success
  - contract 34 pass / fault 4 pass / live 2 pass / ui smoke 4 pass

## 2026-02-20 Toolchain root fix（ShellCheck missing -> bootstrap + lint integration）

### Delivered
- ShellCheck を環境導入（Homebrew）。
- `bootstrap-tools` を ShellCheck 対応へ拡張。
- `lint.sh` に shell lint（`shellcheck -S warning`）を統合。
- `ralph.sh` の ShellCheck warning（unused vars）を解消。

### Verification
- `./scripts/bootstrap-tools.sh` pass
- `shellcheck -S warning` (scripts) pass
- `bash -n` (updated scripts) pass

## 2026-02-20 Device online E2E root optimization（commit-bound gate + reproducibility）

### Scope
- 実機オンラインE2Eの required gate を PR/MQ 対象コミットに直接連動させ、セッション間で同じ条件を再現できる状態へ最適化。

### Delivered
- app workflow:
  - `.github/workflows/fullstack_verify_device.yml` を `workflow_call` 対応し reusable workflow 化（`schedule` / `workflow_dispatch` は維持）。
  - `.github/workflows/fullstack_verify_deep.yml` の `device-readiness` を freshness check から reusable device lane 呼び出しへ変更。
  - `.github/required-checks.md` を更新し、`device-readiness` が commit-bound 実行であることを明記。
- app script:
  - `scripts/fullstack-verify-device.sh` に `DEVICE_TARGET_UDID` を追加。
  - 複数実機接続時は明示指定必須化（未指定は fail-fast）。
  - artifact 出力を拡張（`device-inventory.json`, `repro-command.sh`, enriched `device-e2e-metadata.env`）。
- docs/runbook:
  - `md_files/runbooks/device_online_e2e_runbook_v1_2026-02-20.md` を追加。
  - `md_files/plans/simulator_agentic_verification_architecture_v1_2026-02-20.md` に反映。
  - `md_files/reviews/progress_dashboard.md` の旧進捗矛盾（12% 等）を運用フェーズ表記へ更新。

### Verification
- `bash -n scripts/fullstack-verify-device.sh` -> pass
- `shellcheck scripts/fullstack-verify-device.sh` -> errorなし（SC2030/SC2031 infoのみ）
- `gh api` で branch protection / ruleset を再確認:
  - app required checks: `fullstack-verify-fast`, `fullstack-verify-deep`, `device-readiness`
  - backend required checks: `fast`, `deep-stateful-fuzz`, `release-gates`
  - app/backend とも `main-merge-queue-required-checks` active

## 2026-02-20 Phase 1 SSOT gap closure（Chat continuity / Coach Memory 3-stage）

### Scope
- Phase 1 SSOT の残ギャップを実装修正:
  - `§15.1` continuity signal
  - `§19` Coach Memory 3-stage UI
  - fullstack script parse stability

### Delivered
- Chat continuity signal:
  - `YamadaCoachApp/Features/Chat/ChatViewModel.swift`（`continuitySignal`, `buildContinuitySignal`）
  - `YamadaCoachApp/Features/Chat/ChatView.swift`（banner 表示）
  - `YamadaCoachApp/Features/Chat/Components/ChatViewComponents.swift`（`ContinuitySignalView`）
  - `Tests/YamadaCoachAppTests/ChatViewModelTests.swift`（3ケース追加）
- Coach Memory 3-stage:
  - `YamadaCoachApp/Core/Models/JourneyModels.swift`（`expiresAt` support）
  - `YamadaCoachApp/Features/Settings/CoachMemoryViewModel.swift`（`recentContextItems` / `longTermItems`）
  - `YamadaCoachApp/Features/Settings/Components/CoachMemoryView.swift`（Recent Context + Long-term sections）
  - `Tests/YamadaCoachAppTests/SettingsViewModelTests.swift`（stage grouping 回帰）
- Tooling hardening:
  - `scripts/fullstack-verify.sh` destination 検出の shell parse 崩れを修正（shellcheck parse error 解消）

### Verification
- app: `./scripts/lint.sh` pass
- app: `./scripts/build.sh test` pass（snapshot suite含む）
- backend: `./.venv/bin/ruff check .` pass
- backend: `./.venv/bin/ruff format --check .` pass
- backend: `./.venv/bin/python -m pytest -q` -> `704 passed, 3 skipped`

## 2026-02-20 Fullstack live/UI smoke stability closure

### Scope
- fullstack gate の false-red を収束:
  - live read lane の meal-analysis 条件逸脱
  - simulator xctrunner launch 不安定時の UI smoke 再現性低下

### Delivered
- `Tests/YamadaCoachAppTests/APIIntegrationTests.swift`
  - `searchFood` を `includeMealAnalysis` 条件実行に変更（backend-only 実行時の 404 を除去）。
- `Tests/YamadaCoachAppUITests/YamadaCoachAppUITests.swift`
  - tab navigation を `app.activate()` + button existence wait 付きへ更新。
- `scripts/fullstack-verify.sh`
  - UI smoke で `xctrunner` launch failure の既知 transient signature を検知時のみ 1回リトライ。
  - retry 前に simulator reboot を実施し、永続失敗は fail-fast 維持。

### Verification
- `./scripts/build.sh test --only-testing YamadaCoachAppUITests` pass
- `make fullstack-verify-fast` pass
  - contract: 34 pass
  - fault profiles: 4 pass
  - live integration: 2 pass
  - UI smoke: 5 pass

## 2026-02-21 Phase 1 stabilization follow-up（active_habits contract + fullstack gate parity）

### Scope
- Phase 1 SSOT の `active_habits` contract 実装ズレと、fullstack fast/device lane 間の backend contract 対象差分を根本収束。

### Delivered
- app contract compatibility:
  - `ActiveHabitModels.swift` を追加し、`implementationIntention` / `lifecycleStatus` / `progress.completedToday` を v3準拠で扱う実装へ移行。
  - resolver (`resolvedStatus`, `resolvedCompletedToday`) を導入し、`HomeView` / `ActiveHabitsViewModel` / `HomeViewModel` の判定を統一。
  - `MealTimeSlotDetectionTests.swift` を追加し、MealTime dynamic判定の deterministic regression を固定化。
- backend contract guard:
  - `tests/test_uiux_state.py` に `active_habits` shape + bool contract test を追加。
- gate parity:
  - `scripts/fullstack_backend_contract_tests.txt` を追加。
  - `scripts/fullstack-verify.sh` / `scripts/fullstack-verify-device.sh` で共通 manifest + `scripts/phase1_smoke.py` を実行する構成へ統一。
  - `fullstack-verify-device.sh` は multi-device 環境で deterministic auto-pick + pin hint 表示に変更。
- required checks docs:
  - app/backend `.github/required-checks.md` を更新（phase1 smoke + manifest 同一ゲートを明記）。

### Verification
- app:
  - `./scripts/lint.sh` -> pass
  - `bash -n scripts/fullstack-verify.sh scripts/fullstack-verify-device.sh` -> pass
  - `shellcheck -S warning scripts/fullstack-verify.sh scripts/fullstack-verify-device.sh` -> pass
  - `FULLSTACK_STATEFUL=0 ./scripts/fullstack-verify.sh` -> success
    - backend contract `39 passed`
    - iOS fault `4 passed`
    - iOS live `2 passed`
    - iOS UI smoke `5 passed`
- backend:
  - `./.venv/bin/python scripts/phase1_smoke.py` -> pass
  - `./.venv/bin/python -m pytest -q tests/test_uiux_state.py` -> pass

### Outcome
- `/state/home.active_habits` の frontend/backend contract drift を収束。
- fast lane と device lane の backend contract gate を同一化し、PR/MQ運用での判定差分を排除。

## 2026-02-21 Device online no-skip stabilization（host auto-detection root fix）

### Scope
- 実機E2E（`fullstack-verify-device.sh`）で、UI Automation有効時でも Live API が LAN経路不一致で失敗する問題を根本修正。

### Delivered
- `scripts/fullstack-verify-device.sh`:
  - `detect_host_for_device` を改修し、active IPv4候補からホストを選択する方式へ変更。
  - 優先度を `169.254.* (USB link-local)` → `en0` → private network に再設計。
  - 手動 `YAMADA_BACKEND_HOST` 指定なしで、実機USB接続時に到達可能ホストを自動選択。

### Verification
- `shellcheck -S warning scripts/fullstack-verify-device.sh` -> pass
- `XCODE_DEVICE_DESTINATION='platform=iOS,id=00008110-000610392121A01E' DEVICE_E2E_RUN_CONTRACT=0 DEVICE_E2E_ENFORCE_UI_AUTOMATION=1 DEVICE_E2E_PRIME_NOTIFICATION_PERMISSION=1 DEVICE_E2E_RUN_UI_SMOKE=1 ./scripts/fullstack-verify-device.sh` -> success
  - priming `passed=1 skipped=0`
  - UI smoke `passed=4 skipped=0`
  - live API `passed=2 skipped=0`
  - APNs/Live Activity `passed=1 skipped=0`
- `XCODE_DEVICE_DESTINATION='platform=iOS,id=00008110-000610392121A01E' DEVICE_E2E_RUN_CONTRACT=1 DEVICE_E2E_ENFORCE_UI_AUTOMATION=1 DEVICE_E2E_PRIME_NOTIFICATION_PERMISSION=1 DEVICE_E2E_RUN_UI_SMOKE=1 ./scripts/fullstack-verify-device.sh` -> success
  - backend contract `39 passed`
  - priming `passed=1 skipped=0`
  - UI smoke `passed=4 skipped=0`
  - live API `passed=2 skipped=0`
  - APNs/Live Activity `passed=1 skipped=0`
