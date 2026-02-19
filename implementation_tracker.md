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

> **Phase 7 進行中 (2026-02-19)**:
> Phase 6 (T57-T93) で表面的準拠達成。5エージェント並列レビューで116件の深部ギャップ発見。
> Phase 7 (T94-T161) で行動科学ベースの差別化UXを完全実現する。

**表面的実装: 100%** — 全44機能の基本View/ViewModel/API接続は完了。
**行動科学UX深化: 0%** — Phase 7 (68タスク) で Compassionate Streak / Evidence 3-Layer / Trust Calibration / Recovery Flow を実装。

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

## Phase 7: SSOT v3.0 行動科学UX深化 (T94-T161) — 進行中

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
