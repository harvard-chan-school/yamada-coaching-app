# Session Log (逆時系列)

## 2026-02-20 — Session 8: Device E2E運用の根本最適化（commit-bound gate + reproducibility）
- **成果**: 実機オンラインE2Eの再現性とPR/MQゲート整合を根本改善。
  - app: `.github/workflows/fullstack_verify_device.yml` を `workflow_call` 対応し reusable workflow 化。
  - app: `.github/workflows/fullstack_verify_deep.yml` の `device-readiness` を「main鮮度チェック」から「PR/merge_group対象SHAの実機レーン実行」へ変更。
  - app: `scripts/fullstack-verify-device.sh` に再現性強化を実装。
    - 複数端末接続時は明示指定必須（`XCODE_DEVICE_DESTINATION` or `DEVICE_TARGET_UDID`）。
    - artifacts に `device-e2e-metadata.env` / `device-inventory.json` / `repro-command.sh` を出力。
  - app: runbook 追加 `md_files/runbooks/device_online_e2e_runbook_v1_2026-02-20.md`。
  - docs: `progress_dashboard.md` の進捗矛盾を解消し、運用フェーズ指標へ更新。
- **検証**:
  - `bash -n scripts/fullstack-verify-device.sh` 成功
  - `shellcheck scripts/fullstack-verify-device.sh`（errorなし、既存SC2030/SC2031 infoのみ）
  - `gh api` で app/backend branch protection + ruleset を再確認
    - app required checks: `fullstack-verify-fast`, `fullstack-verify-deep`, `device-readiness`
    - backend required checks: `fast`, `deep-stateful-fuzz`, `release-gates`
    - 両repoとも `main-merge-queue-required-checks` ruleset が `active`
- **次アクション**: self-hosted device runner の稼働率監視と、nightly artifacts の継続レビューへ移行可能。

## 2026-02-19 — Session 7: Stage B T181-T185 実装（lifecycle/chaos/soak/security/release-gates）
- **成果**: `T181-T185` を実装完了し、Stage B全タスク（`T179-T185`）を完了状態へ到達。
  - app: `AppLifecycleTracker` を追加し、`scenePhase` + `willTerminate` を `AppState` 経由でイベント化。`AppLifecycleTrackerTests` を追加。
  - backend: `tests/test_llm.py` に provider chaos tests（rate limit / partial timeout / outage fallback）を追加。
  - backend: `scripts/run_soak_concurrency.py` を追加し、nightly soak/concurrency/replay実行をCIへ統合。
  - backend: `tests/test_security_adversarial.py` を追加し、BOLA/IDOR/token replay/schema abuseを回帰化。
  - backend: `scripts/check_release_gates.py` + `tests/test_release_gates.py` を追加し、coverage/flake/p95/error budgetを判定可能化。
  - backend: `api/routes/events.py` に batch schema abuse guard（non-object item拒否）を追加。
- **検証**:
  - app: `xcodegen generate` / `make format` / `make lint` / `./scripts/build.sh test` 成功
  - backend: `./.venv/bin/ruff format --check .` / `./.venv/bin/ruff check .` 成功
  - backend: `./.venv/bin/python -m pytest -q` 成功（`688 passed, 3 skipped`）
- **次アクション**: Stage Bの実装は完了。nightly soak artifacts と release gate reports の継続監視へ移行可能。

## 2026-02-19 — Session 6: Stage B T180 実装（permission matrix tests）
- **成果**: `T180` を実装完了。Notification permission の `denied/provisional/authorized` 分岐を自動検証可能にし、app/backend 双方の整合を強化。
  - app: `NotificationManager` に `mapAuthorizationStatus` を追加し、`requestAuthorization()` を status-based logging に変更
  - app: `YamadaCoachApp/Core/Events/EventLogger+NotificationPermission.swift` を追加（permission payload 変換を分離）
  - app: `Tests/YamadaCoachAppTests/PushNotificationTests.swift` に permission matrix テストを追加
  - backend: `services/signals_aggregate.py` に grant kind counts（`authorized` / `provisional`）を追加
  - backend: `tests/test_notification_permission_matrix.py` を追加し、`denied -> provisional -> authorized` を統合検証
- **検証**:
  - app: `xcodegen generate` / `make format` / `make lint` / `./scripts/build.sh test` 成功
  - backend: `./.venv/bin/ruff format --check .` / `./.venv/bin/ruff check .` 成功
  - backend: `./.venv/bin/python -m pytest -q` 成功（`678 passed, 3 skipped`）
- **次アクション**: Stage B `T181`（lifecycle scenario suite）へ進行可能。

## 2026-02-19 — Session 5: Stage B T179 実装（device-only APNs/LA E2E）
- **成果**: `T179` を実装完了。device-only workflow と test suite を追加し、permission→delivery→tap→route の検証導線を整備。
  - app: `scripts/fullstack-verify-device.sh`, `Tests/YamadaCoachAppTests/APNsLiveActivityDeviceE2ETests.swift`, `.github/workflows/fullstack_verify_device.yml`, `Makefile` (`fullstack-verify-device`)
  - app: `NotificationManager` を routing一元処理へ整理し、`screen` を root/nested(`data.screen`) 両対応化
  - backend: `services/push_notifications.py` に route hints（`aps.category` / `screen` / `data.screen`）を追加、`tests/test_push_payload_routing.py` を追加
- **検証**:
  - app: `xcodegen generate` / `make format` / `make lint` / `./scripts/build.sh test` 成功
  - backend: `ruff check .` 成功
  - backend: `pytest -q` 成功（`677 passed, 3 skipped`）
- **次アクション**: Stage B `T180`（permission matrix tests）へ進行可能。

## 2026-02-19 — Session 4: Stage A 安定化フォロー
- **成果**: Stage Aの後追い安定化を実施。backend未整形6ファイルを `ruff format` で統一し、`md_files/coverage_matrix_v3_0.md` を backend 側にも追加、`backend_pipeline_spec_v3_0.md` に Stage A 完了スナップショット（§41）を追記。
- **根本修正**: fullstack 実行後に通常テストで `APILiveIntegrationTests` が誤起動するリークを修正。
  - `scripts/fullstack-verify.sh` で live config path を run-local（`.fullstack_tmp.*`）に変更。
  - simulator defaults cleanup を booted simulator 全体に拡張（destination が name 指定でも漏れなく削除）。
  - `APILiveIntegrationTests` は `YAMADA_LIVE_TEST_CONFIG_PATH` が明示された場合のみ config file を読むよう変更し、`UserDefaults` fallback を廃止。
- **検証**:
  - app: `FULLSTACK_STATEFUL_SEED=20260219-stageA FULLSTACK_KEEP_TMP=1 make fullstack-verify-deep` 成功  
    （backend contract `24 passed`, stateful `1 passed`, iOS fault profiles `4 passed`, iOS live `2 passed x 3 iterations`）
  - app: `make format` / `make lint` 成功
  - app: `./scripts/build.sh test` 成功（live integration は opt-in のため skip）
  - backend: `./.venv/bin/ruff format --check .` / `./.venv/bin/ruff check .` 成功
  - backend: `./.venv/bin/python -m pytest -q` 成功（`674 passed, 3 skipped`）

## 2026-02-19 — Session 3: T172-T178 Stage A 実装
- **成果**: Deterministic Coverage Foundation (`T172-T178`) を実装完了。traceability matrix、schema-level contract、stateful fuzz v3、fault profiles、migration compatibility、CI shard化、artifact標準化を反映。
- **追加修正**: Snapshot不安定性を根本対処。`snapshot_reference_date_iso8601` による固定日時注入（MockData/MealTime判定）と snapshot helper の light mode 固定を追加し、基準画像を更新。
- **Files**: app 10 files更新/追加、backend 5 files更新/追加。
- **検証**:
  - app: `xcodebuild test -only-testing:YamadaCoachAppTests` → 320 passed, 2 skipped
  - app: `xcodebuild test -only-testing:YamadaCoachAppSnapshotTests` → 39 passed
  - app: `./scripts/build.sh test` → 成功
  - backend: targeted pytest (`test_frontend_openapi_contract` / `test_migration_compatibility` / `stateful_fuzz`) → 6 passed, 1 skipped
  - backend: `STATEFUL_FUZZ_ENABLED=1 ... ./scripts/run_stateful_fuzz.sh` → 1 passed
  - backend: `./.venv/bin/python -m pytest -q` → 674 passed, 3 skipped
  - app: `make format` / `make lint` pass
  - backend: `ruff format` / `ruff check` (changed py files) pass
- **備考**: snapshot baseline mismatch（31件）は基準画像更新と再現性改善で解消済み。

## 2026-02-17 — Session 2: UI検証環境セットアップ
- **成果**: MockDataモード、シミュレータスクリプト、6 Skills、スナップショットテスト11件、CLAUDE.md更新
- **Files**: +12 files (scripts/sim.sh, scripts/build.sh, MockDataProvider, LaunchArguments, 3 snapshot tests, 6 skills)
- **状態**: BUILD SUCCEEDED, 0 warnings, 11/11 tests pass

## 2026-02-17 — Session 1: プロジェクト初期セットアップ
- **成果**: XcodeGenプロジェクト作成、26 Swiftファイル、全画面骨格、CLAUDE.md
- **研究**: UIUX v3.0 spec, Plates app構造, Meal Analysis API, Backend API catalog, 2026 SwiftUI best practices, YamadaCoachKit調査
- **決定**: MVVM+@Observable (TCA却下), GRDB (SwiftData却下), iOS 17+ (iOS 18のTab API不使用)
- **状態**: BUILD SUCCEEDED
