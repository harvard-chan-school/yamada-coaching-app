# MEMORY — yamada_coaching_app

## 2026-02-19 状態メモ

### 実装済み（今回）
- Live Activity: iOS側 `LiveActivityManager` + backend register/update連携。
- Live Activity register: backendを `user_id + activity_type` 冪等upsert化（token rotation対応）。
- Widget: medium表示を `Day + Today's Focus` へ更新。
- Voice STT: `SpeechAnalyzer` 優先、`SFSpeechRecognizer` fallback。
- Voice Data Controls: Settings > Privacy に
  - `Enable Voice Input`
  - `Store Voice Metadata`
  を追加し、`/account/voice-settings` と同期。
- Snapshot基盤: fixed viewport化、record modeを明示制御。
- Recovery FocusCard crash（index out of range）修正。
- API host運用: `YAMADA_DEV_HOST` / `UserDefaults(dev_api_host)` 優先に変更。

### Backend側で同時完了
- JWTモード匿名バイパスを廃止（auth hardening）。
- BOLAテストのDB隔離を強化。
- APNs outboxを `auto` degraded mode化。
- Live Activity APNs topic fallback追加。
- `/chat/send` で voice設定をサーバー強制適用（voice無効時403、voice_meta無効時非保存）。
- `user_control_settings` に `voice_data_enabled` / `voice_meta_enabled` 追加（migrationあり）。
- Onboarding KPI集計を実イベント優先に変更。

### テスト結果
- iOS: `make test` (`xcodebuild test`) 成功。
- iOS Snapshot: `YamadaCoachAppSnapshotTests` 39/39 成功。
- Backend: `ruff check .` 成功。
- Backend: `pytest -q` 成功（658 passed, 2 skipped）。

### 次の優先事項
1. SnapshotTesting非推奨API (`isRecording`) の `withSnapshotTesting` への移行。
2. Live Activity push通知の実機APNs検証（資格情報あり環境）。
3. backend unittestの外部LLM呼び出しを完全モック化してCI安定化。

## 2026-02-19 追加修正ログ（Remediation）

- backend API契約差分を解消:
  - `/account/profile` 追加（GET/PUT）
  - `/memory` CRUD互換 (`POST /memory`, `PUT/DELETE /memory/{id}`)
  - `/nutrition/confirm` 追加
  - `/push/register` の `environment` alias受理
  - `/state/widget` キー正規化
- frontend実装差分を解消:
  - Voice Data設定を `AppState` 共有状態化し、Chat/MealLogへ即時反映
  - Live Activityを `milestone_countdown` まで連携
  - DB初期化失敗時の `fatalError` を廃止し in-memory fallback
  - Coach Memoryデコードを backend旧形式 (`id/text`) と新形式 (`memory_id/content`) の両対応化
  - 実機ビルド導線 (`scripts/build.sh --device`) を追加
  - iPad向け supported orientation に `PortraitUpsideDown` を追加（generic iOS validation warning解消）
  - `scripts/build.sh` の simulator destination に `arch=$(uname -m)` を明示（duplicate destination warning解消）
- テスト実績:
  - Frontend: `make test` 成功
  - Frontend: `./scripts/build.sh build --destination "generic/platform=iOS"` 成功
  - Backend: `pytest -q` => `665 passed, 2 skipped`
  - Backend: `ruff check .` 成功

## 2026-02-19 追加修正ログ（Toolchain Hardening）

- `make lint`/`make format` の実行系を `xcrun swift-format` に固定。
  - PATH上の旧 `swift-format`（Swift 5.9系）で発生していた構文互換エラーを根本排除。
- 追加ファイル:
  - `.swift-format`
  - `scripts/lint.sh`
  - `scripts/format.sh`
  - `scripts/bootstrap-tools.sh`
- `swiftlint` 未導入時は lint を fail させず、`swift-format lint` を必須ゲートとして実行。
  - SwiftLintは `make bootstrap-tools` で導入可能（Homebrew利用時）。
- Snapshot安定化:
  - `Tests/SnapshotTests/SnapshotTestConfig.swift` で Voice設定UserDefaultsを固定化。
  - `testMealLogView` の基準画像を現行UIに更新。
- 最終検証:
  - `make format` 成功
  - `make lint` 成功
  - `make test` 成功

## 2026-02-19 追加修正ログ（Lint Baseline運用）

- SwiftLint設定を `.swiftlint.base.yml`（基底）+ `.swiftlint.yml`（baseline適用）に分離。
- `scripts/update-swiftlint-baseline.sh` と `make lint-baseline` を追加し、baseline再生成を標準化。
- `scripts/lint.sh` は `CI=true` で swiftlint 未導入をエラー化、ローカルでは案内付きスキップ。
- `scripts/format.sh` / `scripts/lint.sh` の対象に `Widgets/` を追加。
- 検証: `make lint` / `make format` 成功。

## 2026-02-19 Incremental memory (fullstack verification)
- Live fullstack failure root cause: `/feedback` strict schema expected `request_id`, while iOS sent `message_id`.
- Permanent fix:
  - iOS now sends `request_id`.
  - backend `/feedback` keeps strict schema but normalizes legacy `message_id` for backward compatibility.
  - regression locked by `tests/test_feedback_route.py`.
- Verification hardening:
  - `scripts/fullstack-verify.sh` supports repeated runs via `FULLSTACK_ITERATIONS`.
  - `make fullstack-verify-deep` runs 3 iterations for flake detection.
- Current health snapshot:
  - backend contract pack: pass (19 tests)
  - `make fullstack-verify`: pass
  - `make lint`: pass
  - `make format`: pass
- fullstack verifyの不安定要因（固定ポート競合→古いbackendへ誤接続）を潰すため、空きポート自動割当とPID生存チェックを追加。

## 2026-02-19 Memory update (stateful fuzz)
- Deep fullstack verification now includes backend stateful fuzz (Hypothesis state machine).
- New env flags in `scripts/fullstack-verify.sh`:
  - `FULLSTACK_STATEFUL`
  - `FULLSTACK_STATEFUL_EXAMPLES`
  - `FULLSTACK_STATEFUL_STEPS`
- `make fullstack-verify-deep` now runs:
  1) backend contract tests
  2) backend stateful fuzz
  3) iOS live integration tests (3 iterations)
- PR automation added in both repos:
  - app: `.github/workflows/fullstack_verify_deep.yml`
  - backend: `ci.yml` `stateful-fuzz` job
- Fullstack startup reliability hardened by dynamic backend port allocation and process-liveness-gated health check.
- PR workflow note: app側 workflow は backend cross-repo checkout を行うため、必要に応じて `CROSS_REPO_TOKEN` を使用する。

## 2026-02-19 Memory update (stateful fuzz coverage v2)
- Stateful fuzzの網羅性を拡張し、frontend依存の主要遷移を追加:
  - `/state/page/*`, `/state/widget`, `/todos/*`, `/onboarding/*`
  - `/account/voice-settings`, `/account/export`, `/account`, `/account/cancel-delete`
  - `/push/register|unregister`, `/live-activity/register|update`
  - `/nutrition/search`, voice chat (`message_type=voice`) privacy分岐
  - `/auth/token/refresh`, `/auth/token/revoke`
- 新規不具合を検知して修正:
  - `/auth/token/refresh` が naive datetime比較で500になるケースを修正（timezone-safe比較）
  - 回帰テストを `tests/test_auth_jwt.py` に追加
- 実行基盤を強化:
  - app `fullstack-verify.sh`: `FULLSTACK_STATEFUL_SEED` + JUnit出力 + dependency lazy install
  - backend `run_stateful_fuzz.sh`: `STATEFUL_FUZZ_SEED` + `STATEFUL_FUZZ_JUNIT_XML`
  - CI: backend stateful jobを動的ポート化、app/backendとも failure artifact upload を追加
- 検証結果:
  - `make fullstack-verify-deep` 成功（contract 20 pass / stateful 1 pass / iOS live 3反復 pass）
  - `make lint` / `make format` 成功
  - backend `pytest -q tests/test_auth_jwt.py` 成功（19 pass）

## 2026-02-19 Plan memory (remaining coverage, no implementation yet)
- 残り網羅に対して2段階連続実装方針を確定。
- Phase A (`T172-T178`): deterministic coverage foundation を先行。
- Phase B (`T179-T185`): 実機/外部依存/耐久/攻撃系まで拡張。
- Exit Criteriaを数値で固定（coverage/flaky/repro/device success/security）。
- このターンは方針更新のみで、実装変更は未着手。
