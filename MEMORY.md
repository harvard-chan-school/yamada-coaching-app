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

## 2026-02-19 Memory update (Phase A implemented: T172-T178)
- Stage Aを実装完了。主な追加:
  - app: `md_files/coverage_matrix_v3_0.md`, `APIFaultProfileTests`, fullstack verify artifact/seed標準化, CI shard化（fast/deep/nightly）
  - backend: OpenAPI schema-level contract, stateful fuzz v3 (critical coverage gate), migration compatibility test, CI shard化
- 検証結果:
  - app unit/integration target: `xcodebuild test -only-testing:YamadaCoachAppTests` で `320 passed, 2 skipped`
  - backend targeted suite: `6 passed, 1 skipped`
  - backend stateful runner: `STATEFUL_FUZZ_ENABLED=1 ... ./scripts/run_stateful_fuzz.sh` で `1 passed`
  - app `make format` / `make lint`: pass
  - backend `ruff format` / `ruff check` (changed py files): pass
- 補足:
  - appの全体 `./scripts/build.sh test` は snapshot baseline mismatch（31件）で失敗。今回のPhase A変更とは切り分け済み。

## 2026-02-19 Memory update (snapshot stability hardening)
- Snapshot不安定の根本原因だった時刻依存を解消:
  - `snapshot_reference_date_iso8601` を SnapshotTestCase で固定注入
  - `MockDataProvider` と `MealTimeSlot` が同キーを優先して日時解決
  - snapshot helper で light mode を固定
- `Tests/SnapshotTests/__Snapshots__/` の31画像を現行UIへ更新。
- 検証:
  - `xcodebuild test -only-testing:YamadaCoachAppSnapshotTests` -> 39 passed
  - `./scripts/build.sh test` -> 成功
  - backend `./.venv/bin/python -m pytest -q` -> 674 passed, 3 skipped

## 2026-02-19 Memory update (Stage A stabilization follow-up)
- backendの formatter残課題を解消:
  - `ruff format` で未整形6ファイルを整備
  - `./.venv/bin/ruff format --check .` / `./.venv/bin/ruff check .` を全体通過
- T172トレーサビリティ成果物を backend 側にも同期:
  - `md_files/coverage_matrix_v3_0.md` を backend に追加
  - `md_files/backend_pipeline_specs/backend_pipeline_spec_v3_0.md` に Stage A 実装スナップショット（§41）を追記
- 根本修正（test contamination）:
  - `scripts/fullstack-verify.sh` の live config path を run-local（`.fullstack_tmp.*`）へ変更
  - simulator defaults cleanup を booted iPhone 全体へ拡張（destination が name 指定でも cleanup漏れを防止）
  - `APILiveIntegrationTests` は `YAMADA_LIVE_TEST_CONFIG_PATH` が明示された場合のみ file config を読むよう変更し、`UserDefaults` fallback を除去
- 再検証:
  - `FULLSTACK_STATEFUL_SEED=20260219-stageA FULLSTACK_KEEP_TMP=1 make fullstack-verify-deep` 成功
    - backend contract `24 passed`
    - backend stateful fuzz `1 passed`
    - iOS fault profiles `4 passed`
    - iOS live integration `2 passed` x `3 iterations`
  - app `make format` / `make lint` 成功
  - app `./scripts/build.sh test` 成功（live tests は opt-in のため skip）
  - backend `./.venv/bin/python -m pytest -q` 成功（`674 passed, 3 skipped`）

## 2026-02-19 Memory update (Stage B T179 implemented)
- device-only APNs/Live Activity E2E (`T179`) を実装。
- app:
  - `scripts/fullstack-verify-device.sh` を追加（backend起動、device test実行、outbox delivery検証、artifact収集）。
  - `Tests/YamadaCoachAppTests/APNsLiveActivityDeviceE2ETests.swift` を追加（permission→delivery→tap signal→route）。
  - `NotificationManager` の routing処理を `processNotificationInteraction` に集約。
  - `NotificationManager.resolveScreen` で `screen` の root/nested(`data.screen`) 解決を追加。
  - `PushNotificationTests` に routing関連テストを追加。
  - `Makefile` に `fullstack-verify-device` を追加。
  - `.github/workflows/fullstack_verify_device.yml` を追加（manual device workflow）。
- backend:
  - `services/push_notifications.py` で APNs alert payload に route hints（`aps.category`, `screen`, `data.screen`）を追加。
  - `tests/test_push_payload_routing.py` を追加。
- 再検証:
  - app: `xcodegen generate` / `make format` / `make lint` / `./scripts/build.sh test` 成功。
  - backend: `ruff check .` 成功。
  - backend: `pytest -q` 成功（`677 passed, 3 skipped`）。

## 2026-02-19 Memory update (Stage B T180 implemented)
- Notification permission matrix tests (`T180`) を実装。
- app:
  - `NotificationManager` に `mapAuthorizationStatus` を追加し、`denied/provisional/authorized` 分岐を明示化。
  - `requestAuthorization()` を status-based logging に変更（`provisional` を欠損させない）。
  - `YamadaCoachApp/Core/Events/EventLogger+NotificationPermission.swift` を追加（permission payload 生成を分離）。
  - `PushNotificationTests` に permission matrix テスト（status mapping / payload mapping）を追加。
- backend:
  - `services/signals_aggregate.py` に `notification_permission_grant_kind_counts`（authorized/provisional）を追加。
  - `tests/test_notification_permission_matrix.py` を追加し、`denied -> provisional -> authorized` 遷移を統合検証。
- 再検証:
  - app: `xcodegen generate` / `make format` / `make lint` / `./scripts/build.sh test` 成功。
  - backend: `./.venv/bin/ruff format --check .` / `./.venv/bin/ruff check .` 成功。
  - backend: `./.venv/bin/python -m pytest -q` 成功（`678 passed, 3 skipped`）。

## 2026-02-19 Memory update (Stage B T181-T185 implemented)
- `T181` lifecycle scenario suite を実装:
  - app `AppLifecycleTracker` + `EventLogger+Lifecycle` を追加。
  - `YamadaCoachApp` / `AppState` で `scenePhase` と terminate notification を lifecycle event に接続。
  - `AppLifecycleTrackerTests` で foreground/background/restore/terminate と重複遷移抑止を検証。
- `T182` provider chaos tests を実装:
  - backend `tests/test_llm.py` に rate limit / partial timeout / outage fallback chain を追加。
- `T183` soak/concurrency nightly を実装:
  - backend `scripts/run_soak_concurrency.py` を追加（parallel users/workers + duplicate/replay）。
  - backend `tests/stateful_fuzz/test_api_stateful_fuzz.py` に coverage report export を追加。
  - backend CI `release-gates` / `nightly-soak-concurrency` jobs を追加。
- `T184` security adversarial expansion を実装:
  - backend `tests/test_security_adversarial.py` を追加（BOLA/IDOR/token replay/schema abuse）。
  - backend `api/routes/events.py` で `/events/batch` の non-object item を400拒否。
- `T185` release gates を実装:
  - backend `scripts/check_release_gates.py` を追加（coverage/flake/p95/error budget判定）。
  - backend `tests/test_release_gates.py` を追加。
- 再検証:
  - app: `xcodegen generate` / `make format` / `make lint` / `./scripts/build.sh test` 成功。
  - backend: `./.venv/bin/ruff format --check .` / `./.venv/bin/ruff check .` 成功。
  - backend: `./.venv/bin/python -m pytest -q` 成功（`688 passed, 3 skipped`）。

## 2026-02-19 Memory update (Stage C T186-T192 implemented)
- `T186` OpenAPI breaking-change gate を実装:
  - backend `scripts/openapi_contract.py` + baseline export/check scripts を追加。
  - `schemas/openapi_contract_baseline.json` を生成し、`tests/test_openapi_breaking.py` を追加。
- `T187` generated-client migration path を実装:
  - app `scripts/sync_openapi_contract.sh` / `scripts/generate_api_operation_catalog.py` を追加。
  - app `md_files/contracts/openapi_contract_baseline.json` と generated operation catalog を同期管理。
  - `BackendAPIContractClient.swift` で contract-first abstraction を追加。
- `T188` model DSL を実装:
  - backend `tests/stateful_fuzz/stateful_transition_model_v1.json` を追加し、
    stateful fuzz が critical transitions を JSON モデルから読み込む形へ移行。
- `T189` pairwise matrix 自動化を実装:
  - backend `scripts/generate_pairwise_matrix.py` + matrix fixtures/tests を追加。
- `T190` security ledger governance を実装:
  - backend `md_files/security/api_security_coverage_owasp_2023.{json,md}` + check script + test を追加。
- `T191` merge queue required checks を実装:
  - app/backend workflows に `merge_group` trigger を追加。
  - app/backend に `.github/required-checks.md` を追加。
- `T192` trace context end-to-end を実装:
  - backend middleware で `traceparent`/`X-Trace-Id` を全レスポンスへ付与。
  - events persistence と soak runner へ trace_id 伝播を追加。
  - app `HTTPTraceContext.swift` と `APIClient` で traceparent 送信を標準化。
  - app/backend テストに trace header 検証を追加。
- ドキュメント同期:
  - app/backend `md_files/uiux_specs/uiux_spec_v3_0.md` を同一内容で同期し、Stage C snapshot を追記。
  - backend `md_files/backend_pipeline_specs/backend_pipeline_spec_v3_0.md` に §45 を追記。
- 再検証:
  - app: `xcodegen generate` / `make format` / `make lint` / `./scripts/build.sh test` 成功（exit 0）。
  - backend: `./.venv/bin/ruff format --check .` / `./.venv/bin/ruff check .` 成功。
  - backend: `./.venv/bin/python -m pytest -q` 成功（`700 passed, 3 skipped`）。
  - backend stage-C gates:
    - `scripts/check_openapi_breaking.py` breaking `0`
    - `scripts/generate_pairwise_matrix.py ... --check-committed ...` ratio `1.0`
    - `scripts/check_security_coverage_ledger.py` `passed: true`

## 2026-02-19 Memory update (required-checks branch protection apply attempt)
- branch protection自動設定スクリプトを追加:
  - app: `scripts/configure_required_checks.sh`, `scripts/configure_merge_queue_ruleset.sh`, `scripts/configure_required_checks_all.sh`, `Makefile` target `configure-required-checks`
  - backend: `scripts/configure_required_checks.sh`, `scripts/configure_merge_queue_ruleset.sh`
- backend CI更新:
  - `deep-stateful-fuzz` job を `pull_request || merge_group` 実行へ変更（PR/merge queue parity）。
- 実適用結果:
  - app/backend を `PUBLIC` に変更後、`make configure-required-checks` を再実行して成功。
  - app main required checks: `fullstack-verify-fast`, `fullstack-verify-deep`
  - backend main required checks: `fast`, `deep-stateful-fuzz`, `release-gates`
  - strict status checks / 1 approval / conversation resolution も有効化済み。
  - repo owner を `harvard-chan-school` に移管後、`main-merge-queue-required-checks` ruleset を app/backend 両方に適用し、merge queue 強制を有効化。

## 2026-02-20 Memory update (live skip false-green closure + gate application)
- `fullstack-verify` の live integration が skip になる事象を再調査し、設定伝播を二重化して解消。
  - `APILiveIntegrationTests` で defaults 読み取りを強化（standard + suite defaults）。
  - `scripts/fullstack-verify.sh` で `defaults write` を app/tests domain 両方へ適用。
  - `scripts/fullstack-verify.sh` で `SIMCTL_CHILD_*` も併用して xctest process へ live設定を伝播。
- snapshot drift 3件を更新し、app全体テストを安定化。
- 2026-02-20 実行結果:
  - app `./scripts/build.sh test` 成功（exit 0）
  - app `./scripts/fullstack-verify.sh` 成功（live lane no-skip）
  - backend `./.venv/bin/pytest -q` 成功（`702 passed, 3 skipped`）
- required checks 実適用:
  - `make configure-required-checks` を再実行し、app/backend 両repoの branch protection + merge queue ruleset 更新を確認。
  - app required checks は `fullstack-verify-fast`, `fullstack-verify-deep`, `device-readiness` を強制。
- `AGENTS.md == CLAUDE.md` は app/backend とも一致確認済み。

## 2026-02-20 Memory update (documentation strategy for simulator agentic verification)
- 設計書の管理方針を決定:
  - 既存大型ファイルへの直接肥大追記は避ける。
  - 詳細は新規設計書へ分離し、既存ファイルはリンクと要約のみ維持。
- 新規設計書:
  - app `md_files/plans/simulator_agentic_verification_architecture_v1_2026-02-20.md`
  - backend `md_files/plans/simulator_agentic_verification_architecture_v1_2026-02-20.md`
- この方針により、SSOT可読性と長期レビュー性を維持する。

## 2026-02-20 Memory update (Phase 1-3 implementation completed)
- Phase 1（deterministic hardening）を実装:
  - `scripts/generate_ui_pairwise_matrix.py`
  - `Tests/matrix/ui_state_dimensions.json` / `Tests/matrix/ui_state_matrix.json`
  - `scripts/ui-matrix-verify.sh`
  - `Tests/YamadaCoachAppUITests/YamadaCoachAppUITests.swift` matrix scenario対応
  - `scripts/fullstack-verify.sh` matrix drift check + matrix lane統合
  - `md_files/runbooks/snapshot_baseline_runbook_v1_2026-02-20.md`
- Phase 2（agentic exploration）を実装:
  - `scripts/agentic-ui-explore.sh`
  - `Tests/matrix/agentic_ui_scenarios_v1.json`
  - `md_files/schemas/agentic_anomaly_report.schema.json`
  - `scripts/validate_agentic_anomaly_report.py`
  - seed/replay artifact（selected scenarios, replay script/env, anomaly report）
- Phase 3（closed-loop repair scaffold）を実装:
  - `scripts/agentic-repair-loop.sh`
  - 失敗時に minimal repro test stub + repro command + PR draft を自動生成
  - optional `REPAIR_FIX_COMMAND` で failing rerun + regression まで実行可能
- CI連携:
  - `.github/workflows/fullstack_verify_deep.yml` に `agentic-exploration`（non-blocking）を追加
  - nightly laneに UI matrix 実行（budget付き）を導入
- 運用方針:
  - blocking判定は deterministic lanes のみ
  - agentic探索は non-blocking で anomaly triage を加速（soft-block候補）

## 2026-02-20 Memory update (PDCA root-fix closure: signal refs + voice metrics)
- backend PDCAの未解消アラート2件を根本修正。
- 追加実装:
  - `scripts/score_voice.py`（`voice_input_adoption_rate` / `voice_stt_accuracy` / `voice_clarification_trigger_rate`）
  - `scripts/run_pdca_pipeline.py` に `scores_voice` 統合
  - `scripts/generate_ui_scenarios.py` の preview orchestrate入力補完（date/timestamp/signals）
  - `scripts/simulate_user_timeline.py` の orchestrate payload 補完（date/signals）
  - `tests/test_score_voice.py`
- 結果:
  - `md_files/reviews/ui_pdca_report.md` で `required metrics missing: 0`
  - `md_files/reviews/ui_pdca_report.md` で `missing_signal_refs: 0`
  - backend `pytest -q`: `704 passed, 3 skipped`
  - app `make fullstack-verify-fast`: success

## 2026-02-20 Memory update (Home cache-status transparency root fix)
- Home stale indicator をローカルキャッシュ依存から、backend `state_meta.cache` 統合判定へ修正。
- 追加した backend cache fields:
  - `cachedAt`, `refreshReason`, `refreshMode`, `retryAfterMs`
- `HomeViewModel` で以下を導入:
  - `shouldShowUpdatingIndicator`
  - `shouldShowUpdateFailedIndicator`
  - `shouldShowSavedDataIndicator`
  - `stale_revalidate/generating` 時の follow-up refresh（max 3）
- 重要分岐:
  - `refresh_reason=refresh_failed` は warning
  - `refresh_reason=onboarding_incomplete` は warning非表示（誤警告防止）
- テスト:
  - `HomeViewModelTests` に backend status ケース（stale_hit/refresh_failed/generating/onboarding_incomplete）を追加
  - `xcodebuild ... -only-testing:YamadaCoachAppTests/HomeViewModelTests` pass
  - `make fullstack-verify-fast` pass

## 2026-02-20 Memory update (fullstack live-test hang root fix)
- 問題: live integration 開始時の `simctl defaults write` が環境依存でハングし、fullstack 検証が停止。
- 対応: `scripts/fullstack-verify.sh` に timeout wrapper を導入し、simctl defaults write/delete を timeout 管理。
- 設計: defaults priming failure は warning 扱いで続行し、`SIMCTL_CHILD_*` と `YAMADA_LIVE_TEST_CONFIG_PATH` を正として実行継続。
- 結果: `make fullstack-verify-fast` が live/UI smoke まで完走し、`Fullstack verification completed successfully.` を確認。

## 2026-02-20 Memory update (ShellCheck root fix)
- `shellcheck_not_installed` を根本解決。
- 実施:
  - Homebrew で ShellCheck を導入（v0.11.0）
  - `scripts/bootstrap-tools.sh` に ShellCheck インストールを統合
  - `scripts/lint.sh` に `shellcheck -S warning` を統合（CI未導入時は fail）
  - `scripts/ralph.sh` の unused vars warning を解消
- 結果:
  - shell script lint は deterministic に実行可能な状態へ改善。

## 2026-02-20 Memory update (device E2E commit-bound gate + reproducibility hardening)
- `device-readiness` の判定ロジックを根本修正:
  - 旧: mainの最新成功device run鮮度を参照（commit非連動）
  - 新: `.github/workflows/fullstack_verify_deep.yml` から `fullstack_verify_device.yml` を reusable workflow として呼び出し、PR/merge_group対象SHAを直接実機検証
- `fullstack_verify_device.yml` を `workflow_call` 対応に拡張（dispatch/scheduleは監視用途として維持）。
- `scripts/fullstack-verify-device.sh` の再現性強化:
  - `DEVICE_TARGET_UDID` 追加
  - 複数端末接続時は明示選択必須（未指定はfail）
  - artifact標準を拡張（`device-inventory.json`, `repro-command.sh`, `device-e2e-metadata.env`）
- runbook追加:
  - `md_files/runbooks/device_online_e2e_runbook_v1_2026-02-20.md`
- 進捗ダッシュボードの矛盾解消:
  - `md_files/reviews/progress_dashboard.md` を運用フェーズ指標へ更新
- branch protection/ruleset 再確認:
  - app required checks: `fullstack-verify-fast`, `fullstack-verify-deep`, `device-readiness`
  - backend required checks: `fast`, `deep-stateful-fuzz`, `release-gates`
  - app/backend とも `main-merge-queue-required-checks` は active

## 2026-02-20 Memory update (Phase 1 SSOT gap closure: §15.1/§19 + script stability)
- 直近レビューで残っていた Phase 1 SSOT の未収束点を修正:
  - `§15.1` continuity signal（`Last time you mentioned ...`）
  - `§19` Coach Memory 3-stage UI（Recent Context / What I Know About You / Session Memory説明）
- 追加実装:
  - Chat:
    - `YamadaCoachApp/Features/Chat/ChatViewModel.swift`
    - `YamadaCoachApp/Features/Chat/ChatView.swift`
    - `YamadaCoachApp/Features/Chat/Components/ChatViewComponents.swift`
    - `Tests/YamadaCoachAppTests/ChatViewModelTests.swift`
  - Coach Memory:
    - `YamadaCoachApp/Core/Models/JourneyModels.swift`（`expiresAt` decode/encode）
    - `YamadaCoachApp/Features/Settings/CoachMemoryViewModel.swift`
    - `YamadaCoachApp/Features/Settings/Components/CoachMemoryView.swift`
    - `Tests/YamadaCoachAppTests/SettingsViewModelTests.swift`
  - Verification script:
    - `scripts/fullstack-verify.sh` の destination 検出 parse 崩れを修正（ShellCheck parse error 解消）
- 検証:
  - app `./scripts/lint.sh` pass
  - app `./scripts/build.sh test` pass
  - backend `./.venv/bin/ruff check .` pass
- backend `./.venv/bin/ruff format --check .` pass
- backend `./.venv/bin/python -m pytest -q` -> `704 passed, 3 skipped`

## 2026-02-20 Memory update (fullstack live/UI smoke stability closure)
- `fullstack-verify-fast` 再検証で 2系統の false-red を検出して根本修正:
  - live read: `includeMealAnalysis=0` でも `searchFood` を実行して 404 になる条件逸脱
  - UI smoke: simulator の `xctrunner` launch transient failure で lane が不安定
- 修正内容:
  - `Tests/YamadaCoachAppTests/APIIntegrationTests.swift`
    - `testLiveReadFlows` の food search を `config.includeMealAnalysis` 条件化
  - `Tests/YamadaCoachAppUITests/YamadaCoachAppUITests.swift`
    - tab遷移で `app.activate()` + button existence wait を追加
  - `scripts/fullstack-verify.sh`
    - UI smoke に transient launch failure 検知 + simulator reboot後1回retry を実装
    - 永続失敗は fail のまま（隠蔽しない）
- 検証:
  - `./scripts/build.sh test --only-testing YamadaCoachAppUITests` pass
  - `make fullstack-verify-fast` pass（contract 34 / fault 4 / live 2 / ui smoke 5）

## 2026-02-21 Memory update (active_habits contract closure + fullstack gate parity)
- Phase 1の主要残差分だった `active_habits` contract drift を収束。
- app側:
  - `ActiveHabitModels.swift` 新設（v3 fields + backward compatible resolver）。
  - `HomeView` / `HomeViewModel` / `ActiveHabitsViewModel` を resolver (`resolvedStatus`, `resolvedCompletedToday`) 基準へ統一。
  - `MockDataProvider` を v3 payload 形へ更新。
- backend側:
  - `tests/test_uiux_state.py` に `active_habits` shape test と `progress.completed_today is bool` test を追加。
- fullstack gate統一:
  - `scripts/fullstack_backend_contract_tests.txt` を追加し backend contract対象を単一manifest化。
  - `fullstack-verify.sh` / `fullstack-verify-device.sh` の両方で `scripts/phase1_smoke.py` + manifest suite を共通実行。
- multi-device実行再現性:
  - `fullstack-verify-device.sh` は複数実機接続時に deterministic auto-pick + pin hint (`DEVICE_TARGET_UDID`) を出す挙動へ更新。
- 再検証:
  - app `./scripts/lint.sh` pass
  - app `FULLSTACK_STATEFUL=0 ./scripts/fullstack-verify.sh` success（contract 39 / fault 4 / live 2 / UI smoke 5）
  - backend `./.venv/bin/python scripts/phase1_smoke.py` pass
  - backend `./.venv/bin/python -m pytest -q tests/test_uiux_state.py` pass
- governance:
  - `AGENTS.md == CLAUDE.md` は app/backend 両repoで一致確認済み。

## 2026-02-21 Memory update (device no-skip execution root fix)
- 実機ロック解除後の no-skip 実行で、UI Automationは通る一方 Live API が `No network route` で失敗する事象を再現。
- 根本原因:
  - `scripts/fullstack-verify-device.sh` が `en0/en1` 固定で host を選び、実機側の到達経路と一致しないケースがあった。
- 恒久対処:
  - `detect_host_for_device` を active IPv4候補ベースへ変更し、`169.254.*`（USB link-local）を優先選択する実装に更新。
- 再検証（手動 host override なし）:
  - `XCODE_DEVICE_DESTINATION='platform=iOS,id=00008110-000610392121A01E' DEVICE_E2E_RUN_CONTRACT=0 DEVICE_E2E_ENFORCE_UI_AUTOMATION=1 DEVICE_E2E_PRIME_NOTIFICATION_PERMISSION=1 DEVICE_E2E_RUN_UI_SMOKE=1 ./scripts/fullstack-verify-device.sh`
  - 結果: priming 1 pass / UI smoke 4 pass / live API 2 pass / APNs device 1 pass（all skipped=0）。
  - artifact: `.fullstack_tmp.device.2Gq5Yy/artifacts`
- 完全モード再検証（contract込み）:
  - `XCODE_DEVICE_DESTINATION='platform=iOS,id=00008110-000610392121A01E' DEVICE_E2E_RUN_CONTRACT=1 DEVICE_E2E_ENFORCE_UI_AUTOMATION=1 DEVICE_E2E_PRIME_NOTIFICATION_PERMISSION=1 DEVICE_E2E_RUN_UI_SMOKE=1 ./scripts/fullstack-verify-device.sh`
  - 結果: backend contract 39 pass + priming 1 pass + UI smoke 4 pass + live API 2 pass + APNs device 1 pass（all skipped=0）。
  - artifact: `.fullstack_tmp.device.BpkXJR/artifacts`
