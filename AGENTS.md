# Yamada Coaching App — iOS Frontend (SwiftUI)

## Overview

ヘルスケアAIコーチングアプリのiOSフロントエンド。JITAI / SDT / ゲーミフィケーション / BCT の研究フレームに基づき、
バックエンドの全ポテンシャルをフルに活用して最高のUIUXを提供する。

**SSOT (UI/UX 仕様)**: `md_files/uiux_specs/uiux_spec_v3_0.md` (ローカルコピー)
**Original SSOT**: `/Users/odasoya/yamada_coaching_backend/md_files/uiux_specs/uiux_spec_v3_0.md`

## Traceability & Progress Management

長期開発の一貫性を維持するための仕組み:

| ファイル | 目的 | 更新タイミング |
|---------|------|--------------|
| `md_files/implementation_tracker.md` | 44機能の実装進捗マトリクス | 各Feature完了時 |
| `md_files/reviews/progress_dashboard.md` | 全体進捗・メトリクス・リスク | 各セッション終了時 |
| `md_files/handovers/session_log.md` | 全セッションの要約（逆時系列） | 各セッション終了時 |
| `md_files/handovers/handoff_YYYY-MM-DD.md` | 詳細ハンドオフ（次セッション用） | 各セッション終了時 |
| `md_files/adr/` | アーキテクチャ決定記録 | 重要な技術選択時 |
| `md_files/uiux_specs/uiux_spec_v3_0.md` | UI/UX仕様のローカルコピー | バックエンド側更新時に同期 |

### セッション運用ルール
1. **セッション開始時**: `md_files/implementation_tracker.md` と直近の `handoff_*.md` を読む
2. **実装中**: Feature完了ごとに `/feature-done F##` で品質ゲート検証
3. **セッション終了時**: `/handoff` でコンテキスト保存
4. **ADR**: 重要な技術選択があれば `md_files/adr/ADR-###-title.md` を作成

## Architecture & Tech Stack (2026 Best Practices)

### Core
- **言語**: Swift 6.0+ (strict concurrency, Sendable compliance)
- **UI**: SwiftUI (iOS 17+ minimum deployment target)
- **アーキテクチャ**: MVVM with @Observable macro (property-level change tracking)
- **DI**: swift-dependencies (Point-Free) — SwiftUI Environment inspired, test-friendly
- **ナビゲーション**: NavigationStack + NavigationPath (type-safe deep linking)
- **ローカルDB**: GRDB.swift 7.x (SQLite WAL mode, ValueObservation for reactive queries)
- **ネットワーク**: URLSession + async/await (no third-party HTTP libs)
- **ビルド**: XcodeGen (project.yml → .xcodeproj) + Swift Package Manager
- **最小iOS**: 17.0 (@Observable, NavigationStack, Live Activities, WidgetKit)

### Integrations
- **Coaching Backend**: `/Users/odasoya/yamada_coaching_backend` (FastAPI)
  - Auth: JWT (PyJWT) with access/refresh token rotation
  - Key endpoints: /state/home, /chat/send, /events, /todos, /coach/respond
- **Meal Analysis API**: `/Users/odasoya/meal_analysis_api_2/apps/freeform_usda_meal_analysis_api`
  - 画像解析: POST /api/v1/meal-analyses/complete (VLM + USDA)
  - 音声解析: POST /api/v1/meal-analyses/voice (Whisper STT + LLM)
  - SSEストリーミング: /api/v1/meal-analyses/stream (リアルタイム進捗)
  - 食品検索: GET /api/v1/retrieve (Hybrid: BM25 + FAISS + Reranker)
  - メタデータ: GET /api/v1/metadata (13,564 USDA食品, 24h client cache)
- **Plates参照**: `/Users/odasoya/plates` (Flutter版の食事記録UX参考)

## Project Structure

```
yamada_coaching_app/
├── CLAUDE.md                          # THIS FILE
├── project.yml                        # XcodeGen configuration
├── Makefile                           # Convenience commands
├── YamadaCoachApp/
│   ├── App/                           # @main entry, AppDelegate, Configuration
│   ├── Features/                      # Feature modules (1 folder = 1 screen)
│   │   ├── Home/                      # Home screen (3-layer: greeting, focus card, tabs)
│   │   │   └── Components/            # FocusCard, BookendView, HabitCard, etc.
│   │   ├── Chat/                      # AI Coach conversation
│   │   │   └── Components/            # MessageBubble, TypingIndicator, EvidenceCard
│   │   ├── MealLog/                   # Meal recording (photo, voice, search, confirm)
│   │   │   └── Components/            # CameraView, VoiceInputView, NutritionCard
│   │   ├── Journey/                   # Timeline, Story, Milestones, Science Library
│   │   │   └── Components/            # StoryChapter, MilestoneCard, WeeklyChart
│   │   ├── Settings/                  # Profile, Coach Memory, Notifications, Privacy
│   │   │   └── Components/            # MemoryItemRow, NotificationControls
│   │   ├── Onboarding/                # 7-step flow (≤5 min)
│   │   │   └── Components/            # StepIndicator, GoalSelector
│   │   └── Auth/                      # JWT token management, login
│   ├── Core/
│   │   ├── Networking/                # APIClient, APIConfiguration, APIError
│   │   ├── Models/                    # HomeState, CoachResponse, EventEnvelope, etc.
│   │   ├── Storage/                   # GRDB database, local cache, offline queue
│   │   ├── Events/                    # EventLogger (at-least-once, persistent queue)
│   │   ├── Auth/                      # TokenManager, KeychainHelper
│   │   └── Utilities/                 # HapticManager, DateUtils, Extensions
│   ├── DesignSystem/
│   │   ├── Theme/                     # Colors, Typography, Spacing, Shadows
│   │   ├── Components/                # Reusable: Button, Card, Badge, ProgressRing
│   │   └── Animations/               # Celebration, Confetti, Skeleton, Transitions
│   └── Resources/
│       ├── Assets.xcassets/           # App icons, colors, images
│       └── Localizable.xcstrings      # Localization (en primary)
├── Packages/
│   ├── YamadaCoachKit/                # SDK package (from backend repo, evolved)
│   └── MealAnalysisKit/              # Meal API wrapper package
├── Tests/
│   └── YamadaCoachAppTests/
├── Widgets/
│   └── YamadaWidget/                  # WidgetKit + Live Activity
├── .claude/
│   └── commands/                      # Claude Code slash commands
└── md_files/                          # Local reference docs
```

## Working Agreements

### 日本語応答
- 日本語で応答すること（技術用語は英語可）
- **アプリ内テキストは英語**（英語ユーザー向けアプリ）

### SSOT原則
- UI/UX仕様の正式な情報源: `uiux_spec_v3_0.md`
- バックエンドAPI仕様: `/Users/odasoya/yamada_coaching_backend/md_files/backend_pipeline_specs/backend_pipeline_spec_v3_0.md`
- Frontend Contract: `/Users/odasoya/yamada_coaching_backend/md_files/plans/frontend_contract_ios_swiftui_v3_0_2026-02-09.md`
- **フロントエンドの理想体験を常に先に置き、バックエンドはその実現のために設計・改修する**

### 設計原則
- 行動経済学・ゲーミフィケーション・習慣化・JITAI・対話UIの最新研究に基づく
- Duolingo/Noom/WHOOP/Oura/Headspace/BitePalなどの成功事例を抽象化し本質を掴む
- 「感動」に直結する一貫したパーソナライズと物語性、透明性、反復性の削減を意識
- Dark Pattern は一切禁止（confirmshaming, streak guilt, food moralizing 等）
- エビデンスの権威性を3層Progressive Disclosureで自然に提示

### コード品質
- Swift 6 strict concurrency (Sendable compliance, no data races)
- @Observable macro for all view models (not ObservableObject)
- 関数は単一責任、マジックナンバーは定数化
- エラーハンドリングは明示的（暗黙のfallbackではなくエラーを出して止める）
- 未使用コード・importは即座に削除
- Accessibility: WCAG 2.2準拠 (44x44pt touch targets, Dynamic Type, VoiceOver, Reduced Motion)

### Git / Security
- commit, push, merge は明示的指示があるまで絶対に行わない
- APIキーや認証情報は絶対にハードコードしない
- .envファイルはコミットしない
- Keychain にトークンを保存

## Boris式 検証ループ

```
実装 → ビルド確認 → テスト → UI目視確認 → 問題あり? → 修正 → (ループ)
                                               ↓
                                           問題なし → 完了
```

### コマンド
```bash
# XcodeGen でプロジェクト生成
xcodegen generate

# ビルド
./scripts/build.sh build

# テスト (ユニット + スナップショット)
./scripts/build.sh test

# フル検証 (Boris loop: generate → build → test)
./scripts/build.sh verify

# UI目視確認 (シミュレータスクリーンショット)
./scripts/sim.sh full-cycle home
```

### Claude Code Skills (スラッシュコマンド)
| コマンド | 説明 |
|---------|------|
| `/ui-screenshot` | シミュレータの現在の画面をキャプチャして目視確認 |
| `/ui-build-run [screen] [variant]` | ビルド→インストール→起動→スクリーンショット |
| `/ui-check` | 全6画面 × 主要バリアントを一括キャプチャし v3.0 SSOT との整合性検証 |
| `/ui-navigate <screen> [variant]` | 特定画面に遷移してスクリーンショット |
| `/ui-test` | ユニットテスト + スナップショットテスト実行 |
| `/verify-app` | Boris式フル検証（ビルド + テスト + UI目視確認） |

### 画面名とバリアント
- **screen**: `home`, `chat`, `log`, `journey`, `settings`, `onboarding`
- **variant**: `default`, `celebration`, `evening`, `onboarding`

## UI 目視確認ワークフロー (Claude Code 自律開発)

### 概要
Claude Code はシミュレータのスクリーンショットを Read ツールで画像として読み込み、
UIを直接目視確認できる。これにより、コード変更→ビルド→UI確認のサイクルを自律的に回せる。

### ワークフロー

#### 1. コード変更後のUI確認
```bash
# ビルド & インストール & 起動 & スクリーンショット
cd /Users/odasoya/yamada_coaching_app
xcodegen generate
xcodebuild build -project YamadaCoachApp.xcodeproj -scheme YamadaCoachApp \
  -destination "platform=iOS Simulator,id=$(xcrun simctl list devices booted -j | python3 -c "import json,sys;d=json.load(sys.stdin);[print(x['udid']) for r,ds in d['devices'].items() for x in ds if x['state']=='Booted' and 'iPhone' in x['name']][0]")" \
  -derivedDataPath ./DerivedData CODE_SIGNING_ALLOWED=NO -quiet
xcrun simctl install booted ./DerivedData/Build/Products/Debug-iphonesimulator/YamadaCoachApp.app
xcrun simctl terminate booted com.yamadacoach.app 2>/dev/null || true
xcrun simctl launch booted com.yamadacoach.app --mock-data --screen home
sleep 3
mkdir -p /tmp/yamada_ui
xcrun simctl io booted screenshot /tmp/yamada_ui/screenshot.png
# → Read ツールで /tmp/yamada_ui/screenshot.png を画像として読み込む
```

#### 2. MockData モード
- `--mock-data` launch argument でAPIなしにリアルなデータを表示
- `--screen <name>` で特定画面に直接遷移
- `--mock-variant <name>` でバリエーション切替（celebration, evening等）
- MockDataProvider: `YamadaCoachApp/Core/Debug/MockDataProvider.swift`

#### 3. スナップショットテスト
- swift-snapshot-testing による画像ベースの回帰テスト
- テストファイル: `Tests/SnapshotTests/`
- リファレンス画像: `Tests/SnapshotTests/__Snapshots__/`
- UI変更後は旧スナップショットを削除→2回テスト実行（1回目=記録、2回目=合格確認）

#### 4. スクリプト
| スクリプト | 説明 |
|-----------|------|
| `scripts/build.sh build` | ビルド（booted シミュレータ自動検出） |
| `scripts/build.sh test` | 全テスト実行 |
| `scripts/build.sh verify` | Boris loop (generate → build → test) |
| `scripts/sim.sh status` | 起動中シミュレータ確認 |
| `scripts/sim.sh screenshot [path]` | スクリーンショット撮影 |
| `scripts/sim.sh install` | ビルド済みappをインストール |
| `scripts/sim.sh launch [args]` | アプリ起動（launch arguments付き） |
| `scripts/sim.sh full-cycle [screen]` | ビルド→インストール→起動→スクショ一括 |

### バンドルID
- `com.yamadacoach.app`

### DerivedData パス
- `./DerivedData` (プロジェクトルート直下、`.gitignore` 対象)

## Key Design Patterns

### State-Driven UI
- `/state/home` レスポンスがHome画面の唯一のデータソース
- キャッシュ状態(hit/stale_hit/miss/generating)に応じたUI表示
- Progressive loading: skeleton → stale data → fresh data

### Event Sourcing (at-least-once)
- EventLogger: UserDefaults永続キュー + 指数バックオフリトライ (最大5回)
- バッチ送信 (10件/回)
- すべてのユーザーアクションをイベントとして記録

### Trust Calibration (4段階)
1. **Exploring** (Day 1-7): 常に選択肢を提示、ユーザーに聞く
2. **Building** (Week 2-4): 推奨+理由を提示、確認を求める
3. **Established** (Month 2+): デフォルト設定+変更オプション
4. **Mature** (Month 3+): 自動調整+報告

### Celebration 3-Tier
1. **Subtle Nod**: Checkbox bounce + haptic (daily)
2. **Warm**: Card + animation + sound (3-day streak, habit completion)
3. **Grand**: Full-screen confetti + Core Haptics 3-pulse (7-day streak, graduation)

### Evidence 3-Layer Progressive Disclosure
1. **Layer 1 (Hint)**: "Based on [Institution]" gray tag on message
2. **Layer 2 (Card)**: Bottom sheet with institution, claim, evidence strength
3. **Layer 3 (Library)**: Full science library in Journey/Settings

### Morning/Evening Bookend
- **Morning Outlook**: Yesterday's highlight + today's focus
- **Evening Review**: Today's summary + tomorrow's bridge

## API Integration Details

### Coaching Backend (yamada_coaching_backend)
```
Base URL: http://localhost:8000 (dev) / TBD (prod)
Auth: JWT Bearer token (access + refresh rotation)

GET  /state/home?user_id={id}          → HomeState (main screen data)
GET  /state/page/{page_id}?user_id={id} → PageState
GET  /state/widget?user_id={id}         → WidgetState
POST /chat/send                         → Chat message + coach response
GET  /chat/history?user_id={id}         → Message history
POST /events                            → Single event
POST /events/batch                      → Batch events (max 50)
GET  /todos/active?user_id={id}         → Active todos
POST /todos/{id}/action                 → Todo action (accept/complete/skip)
GET  /onboarding/status?user_id={id}    → Onboarding progress
POST /onboarding/step                   → Complete onboarding step
GET  /memory?user_id={id}               → Coach memory items
POST /push/register                     → APNs device token
POST /live-activity/register            → Live Activity push token
POST /nutrition/recognize               → Photo → food recognition
GET  /nutrition/search?q={query}        → Food search
POST /auth/token                        → Legacy → JWT exchange
POST /auth/token/refresh                → Refresh token rotation
POST /feedback                          → User feedback
POST /rewards/claim                     → Reward claim
GET  /account/export?user_id={id}       → Data export
DELETE /account?user_id={id}            → Account deletion
```

### Meal Analysis API (freeform_usda_meal_analysis_api)
```
Base URL: https://freeform-usda-meal-analysis-api-xxx.run.app (prod)
Auth: None (public API)

POST /api/v1/meal-analyses/complete     → Image → full nutrition analysis (30-50s)
POST /api/v1/meal-analyses/voice        → Audio → nutrition analysis (10-15s)
POST /api/v1/meal-analyses/stream       → SSE streaming image analysis
POST /api/v1/meal-analyses/voice/stream → SSE streaming voice analysis
GET  /api/v1/retrieve?q={query}&mode=hybrid → USDA food search (0.3-0.5s)
GET  /api/v1/metadata?compressed=true   → All 13,564 USDA foods (cache 24h)
GET  /health                            → Health check
```

## Screen Specifications (v3.0 SSOT Summary)

### 1. Onboarding (7 steps, ≤5 min)
1. Welcome (10s) → 2. Quick Profile (60s) → 3. Goal Setting (30s) →
4. AI Coach Intro (20s) → 5. First Meal Log (90s) → 6. First Habit (30s) →
7. Notification Permission (15s, value explanation before native dialog)

### 2. Home Screen (3-layer)
- Layer 1: Greeting + Status Bar (always visible)
- Layer 2: Today's Focus Card (dynamic single-card: feedback/habit/celebration/recovery/suggestion)
- Layer 3: Bottom Tab Bar (Home / +Log / Coach / Journey)

### 3. Chat Screen
- Message bubbles (user left, AI right)
- Typing indicator (0.8s delay between multi-part messages)
- Authority hints → Evidence cards (tappable)
- Input: text, photo attachment, voice

### 4. Meal Log Screen
- 3 input modes: Photo (camera/gallery), Voice (SpeechAnalyzer iOS 26 / SFSpeechRecognizer fallback), Text search
- SSE progress display (upload → AI analysis → matching → nutrition calc → done)
- Dish-by-dish accordion with edit capability
- Immediate coach feedback (Praise First pattern)

### 5. Journey Screen
- 3 tabs: Today / This Week / My Story
- Milestone badges, Story chapter narratives
- Science Library (filterable by domain)

### 6. Settings Screen
- Profile, Coach Memory (transparent "What I Know About You"), Coaching Style
- Notifications (frequency, quiet hours), Privacy & Data (export, delete)

## Existing Code Reference

### YamadaCoachKit (既存SDKパッケージ)
- 場所: `/Users/odasoya/yamada_coaching_backend/ios_swiftui/YamadaCoachKit/`
- 46 Swiftファイル, ~9,235行
- Models, Networking (APIClient), ViewModels, Views, Events (at-least-once logger)
- **このコードを Packages/YamadaCoachKit/ にコピーして進化させる**

### Plates App (食事記録UX参考)
- 場所: `/Users/odasoya/plates`
- Flutter (Dart) - 直接コードは移植しないがUXパターンを参考にする
- Key patterns:
  - "Early Win" フェイク完了 (Step 1即完了→実際の処理はStep 2以降)
  - SSE progress display (4ステージ: scanning → analyzing → matching → done)
  - Accordion UI for dish-by-dish editing
  - Transaction-based confirmation (atomic entry + session + daily summary)
  - Celebration 3-tier with confetti animation

## Performance Targets (from v3.0 SSOT)
- `/state/home` p50 ≤ 300ms, p95 ≤ 1000ms
- Chat response p95 ≤ 2000ms
- Time to first coaching message ≤ 300s (5 min from download)
- Day 1 retention ≥ 0.6, Day 7 retention ≥ 0.3
- Celebration engagement rate ≥ 0.6
- Evidence hint exposure rate ≥ 0.3
- Praise first rate ≥ 0.95

## Prohibited Actions (without explicit approval)
- git commit / push / merge
- Deleting files outside workspace
- Modifying production environment
- Reading .env files
- Hardcoding API keys or secrets
