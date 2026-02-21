# Progress Dashboard — yamada_coaching_app

> Last updated: 2026-02-20 | Device E2E commit-bound gate 導入 + 運用runbook整備 | 詳細は `implementation_tracker.md` を参照

## Latest Update (2026-02-20)

- Device online E2Eを根本最適化:
  - `device-readiness` を main鮮度判定から、PR/merge_group対象SHAの実機E2E実行へ変更（reusable workflow化）。
  - `scripts/fullstack-verify-device.sh` を再現性強化（複数端末時の明示選択必須 + inventory/repro artifacts）。
  - `md_files/runbooks/device_online_e2e_runbook_v1_2026-02-20.md` を追加し、handover最小要件を標準化。
  - branch protection/ruleset を再確認（app/backend 両repoとも required checks + merge queue ruleset active）。

- Stage B T181-T185（lifecycle/chaos/soak/security/release-gates）を実装:
  - app: `AppLifecycleTracker` + lifecycle event wiring + lifecycle tests を追加（foreground/background/restore/terminate）
  - backend: `test_llm.py` に provider chaos tests、`test_security_adversarial.py` に BOLA/IDOR/token replay/schema abuse を追加
  - backend: `run_soak_concurrency.py`（nightly soak/concurrency/replay）と `check_release_gates.py`（coverage/flake/p95/error budget gate）を追加
  - backend CI: `release-gates` / `nightly-soak-concurrency` jobs を追加
  - 検証: app `xcodegen generate` / `make format` / `make lint` / `./scripts/build.sh test` 成功、backend `ruff format --check .` / `ruff check .` / `pytest -q` `688 passed, 3 skipped`
- Stage B T180（permission matrix tests）を実装:
  - app: `NotificationManager` の permission status 分岐を明示化し、status-based logging へ変更
  - app: `YamadaCoachApp/Core/Events/EventLogger+NotificationPermission.swift` を追加
  - app: `PushNotificationTests` に denied/provisional/authorized matrix テストを追加
  - backend: `signals_aggregate.py` に grant kind counts（authorized/provisional）を追加
  - backend: `test_notification_permission_matrix.py` を追加し、`denied -> provisional -> authorized` の統合遷移を検証
  - 検証: app `xcodegen generate` / `make format` / `make lint` / `./scripts/build.sh test` 成功、backend `ruff format --check .` / `ruff check .` / `pytest -q` `678 passed, 3 skipped`
- Stage B T179（device-only APNs/Live Activity E2E）を実装:
  - app: `scripts/fullstack-verify-device.sh`, `APNsLiveActivityDeviceE2ETests`, `fullstack_verify_device.yml`, `make fullstack-verify-device`
  - app: `NotificationManager` の tap routing を一元化し、`screen` root/nested data を解決可能化
  - backend: APNs alert payload に route hints（category/screen）を追加し、`test_push_payload_routing.py` を追加
  - 検証: app `xcodegen generate` / `make format` / `make lint` / `./scripts/build.sh test` 成功、backend `pytest -q` `677 passed, 3 skipped`
- Follow-up stabilization:
  - backend未整形6ファイルを `ruff format` で是正し、`ruff format --check .` を全体で通過。
  - backend側にも `md_files/coverage_matrix_v3_0.md` を配置し、`backend_pipeline_spec_v3_0.md` に Stage A 完了スナップショット（§41）を追記。
  - fullstack後の live config リークを根本修正（`fullstack-verify.sh` の config path/cleanup見直し + `APILiveIntegrationTests` の config解決を explicit opt-in 化）。
  - 再検証: `make fullstack-verify-deep` 成功（contract 24 / stateful 1 / fault 4 / live 2x3）、`./scripts/build.sh test` 成功。
- Deterministic Coverage Foundation (`T172-T178`) を実装完了。
- app:
  - `md_files/coverage_matrix_v3_0.md` 追加
  - `scripts/fullstack-verify.sh` の fault profile/artifact/seed標準化
  - CI workflowを fast/deep/nightly shard運用に更新
  - `APIFaultProfileTests` 追加
- backend:
  - OpenAPI schema-level contract検証を追加
  - stateful fuzz v3（critical transition coverage gate）を導入
  - migration compatibility testを追加
  - CI shard化 + artifact標準化
- 検証:
  - app `YamadaCoachAppTests`: 320 passed, 2 skipped
  - app `YamadaCoachAppSnapshotTests`: 39 passed
  - app `./scripts/build.sh test`: 成功
  - backend targeted tests: 6 passed, 1 skipped
  - backend stateful runner: `STATEFUL_FUZZ_ENABLED=1 ... ./scripts/run_stateful_fuzz.sh` で 1 passed
  - backend `./.venv/bin/python -m pytest -q`: 674 passed, 3 skipped
  - app `make format` / `make lint`: pass
  - backend `ruff format` / `ruff check`（changed py files）: pass
- 注意:
  - 旧 snapshot baseline mismatch（31件）は、固定日時注入 + baseline更新で解消済み。

## Overall Progress

```
[████████████████████] 100% (Phase 1 SSOT scope + Stage B/C verification foundation)
```

| Area | Progress | Status |
|------|----------|--------|
| Phase 1 SSOT機能実装 | 100% | Done |
| Deterministic verification gates (fast/deep/nightly) | 100% | Done |
| Device online E2E (APNs/Live Activity) | 100% | Done |
| PR/Merge Queue 同一ゲート | 100% | Done |
| Agentic exploration/repair scaffold | 100% | Done (non-blocking運用) |
| セッション継続runbook/traceability | 95% | In Progress (運用最適化継続) |

## Metrics

| Metric | Value |
|--------|-------|
| iOS test suites | Unit / Snapshot / UI / Live API / Device E2E |
| Required checks (app) | `fullstack-verify-fast`, `fullstack-verify-deep`, `device-readiness` |
| Required checks (backend) | `fast`, `deep-stateful-fuzz`, `release-gates` |
| Merge queue parity | `pull_request` + `merge_group` 同一ゲート |
| Artifact policy | seed/log/xcresult/repro command 必須 |

## Current Phase
**Phase 1仕様運用フェーズ**（実装完了後の品質維持・回帰防止・実機検証の継続）

## Next Actions
1. 実機レーンの運用安定化（runner capacity / queue time監視）
2. nightly soak + release-gates のしきい値逸脱監視
3. handover / runbook の更新を継続しセッション間再現性を固定化

## Risk Register
| Risk | Impact | Mitigation |
|------|--------|------------|
| self-hosted device runner の枯渇 | High | queue監視 + 実行枠管理 + fallback dispatch手順 |
| 外部API挙動ドリフト | High | contract/stateful/release-gates継続運用 |
| セッション間ドキュメント不整合 | High | tracker単一化 + runbook必須運用 |
