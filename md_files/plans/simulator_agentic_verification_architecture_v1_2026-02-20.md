# Simulator Agentic Verification Architecture v1 (2026-02-20)

## 1. Objective
- 実機手動確認への依存を減らし、Simulator上で frontend-backend の整合を高密度に自動検証する。
- 「完全網羅」ではなく、決定論的な必須ゲート + Agentic探索で実運用上の欠陥漏れを最小化する。

## 2. Design Principles (2026)
- Deterministic first: blocking gateは必ず決定論テストで判定する。
- Agent as accelerator: Codexは探索、再現、原因推定、修正提案を加速するが、blocking判定は機械的に確定する。
- Pairwise over exhaustive: 状態爆発を避け、pairwise/t-wayで高効率に相互作用バグを捕捉する。
- Same gate for PR and merge queue: `pull_request` と `merge_group` で同一 required checks を強制する。
- Artifacts or fail: 失敗時に `xcresult + screenshots + logs + repro command` が揃わなければ失敗扱い。

## 3. Architecture Layers

### 3.1 Layer A: Deterministic Blocking Gates
- Unit/Integration/Snapshot/XCUITest を blocking で実行。
- 既存レーンを基盤にする:
  - `fullstack-verify-fast`
  - `fullstack-verify-deep`
  - `device-readiness`
- live integration は skip/zero-pass を失敗扱い（false-green防止）。

### 3.2 Layer B: Combinatorial State Coverage
- 状態次元（auth, permission, network, locale, timezone, dynamic type, cache, onboarding progress, backend fault profile）を定義。
- pairwise matrix を生成し、critical transitionは必須含有。
- matrix drift は CI gate で検知。

### 3.3 Layer C: Agentic Exploration (Non-blocking to Soft-block)
- Codex runner が Simulator を起動し、探索シナリオを実行:
  - 主要画面遷移
  - deep link
  - back/foreground lifecycle
  - permission branch
  - backend degraded mode
- 収集物:
  - screenshots
  - screen recording (optional)
  - UI hierarchy snapshot
  - app/backend logs (trace_id 付き)
- Codex output:
  - anomaly candidates
  - reproducible steps
  - suspected root cause and touched modules

### 3.4 Layer D: Auto-triage and Repair Loop
- 失敗時は以下を自動化:
  1. 最小再現テスト作成（先行）
  2. 修正
  3. 失敗テスト再実行
  4. full suite 回帰
- ループ上限（attempt budget）を設定し、超過時は human review へエスカレーション。

## 4. Existing System Mapping

### 4.1 Current assets to reuse
- app:
  - `scripts/build.sh`
  - `scripts/fullstack-verify.sh`
  - `scripts/fullstack-verify-device.sh`
  - `Tests/YamadaCoachAppUITests/`
  - snapshot baselines + `SnapshotTestCase`
- backend:
  - contract/openapi/pairwise/security/release gate scripts
  - stateful fuzz + soak scripts

### 4.2 Gate policy mapping
- PR required checks:
  - `fullstack-verify-fast`
  - `fullstack-verify-deep`
  - `device-readiness`
- MQ required checks:
  - PR と同一セットを強制（already configured）。

## 5. Execution Plan

### Phase 1 (Deterministic hardening)
- XCUITest test plan matrix を定義（minimum viable dimensions）。
- UI smoke を `fullstack-verify` に統合（already done）し、variant拡張。
- snapshot baseline更新手順を runbook 化。

### Phase 2 (Agentic exploration)
- Codex探索 runner を追加（non-blocking）。
- anomaly report schema（severity, reproducibility, trace links）を標準化。
- flaky exploration の seed/replay を保存。

### Phase 3 (Closed-loop repair)
- failing pattern の自動最小再現テスト生成。
- fix proposal の自動PR draft 化。
- pass率と false positive率を定量監視し、soft-block へ昇格判断。

## 6. Quality Targets
- blocking lanes false-green rate: 0
- flaky test rate (7-day moving): <=2%
- anomaly triage time p50: <=30 min
- reproducible defect ratio: >=90%
- PR/MQ gate parity mismatch: 0

## 7. Risk and Guardrails
- Risk: Agent hallucination on visual anomalies
  - Guardrail: blocking判定は deterministic gate のみ
- Risk: overfitting to known flows
  - Guardrail: pairwise/t-way matrix + random seeded exploration
- Risk: cost/time explosion
  - Guardrail: fast/deep/nightly shards + budget limits

## 8. Ownership
- Frontend test platform owner: app repo
- Backend contract/soak/security gate owner: backend repo
- Cross-cutting traceability owner: shared (app/backend)

## 9. References (primary)
- Apple Xcode / UI automation sessions
- GitHub merge queue (`merge_group`) docs
- W3C Trace Context
- OWASP API Security Top 10 (2023)
- NIST SP 800-142 combinatorial testing

## 10. Change Management
- この文書を詳細設計のSSOTとし、既存の以下文書には要約+参照のみ追記する。
  - `SHARED_TASK_NOTES.md`
  - `implementation_tracker.md`
  - `MEMORY.md`
  - `md_files/uiux_specs/uiux_spec_v3_0.md` (app/backend)
  - `md_files/backend_pipeline_specs/backend_pipeline_spec_v3_0.md`

## 11. Implementation Snapshot (2026-02-20)

### 11.1 Phase 1 delivered
- Pairwise matrix:
  - `Tests/matrix/ui_state_dimensions.json`
  - `Tests/matrix/ui_state_matrix.json`
  - `scripts/generate_ui_pairwise_matrix.py`
- Deterministic matrix lane:
  - `scripts/ui-matrix-verify.sh`
  - `Tests/YamadaCoachAppUITests/YamadaCoachAppUITests.swift` (`testMatrixScenarioLaunchesExpectedSurface`)
- fullstack integration:
  - `scripts/fullstack-verify.sh` (`FULLSTACK_UI_MATRIX*`, matrix drift check)
  - `Makefile` (`ui-matrix-refresh`, `ui-matrix-verify`)
- Snapshot runbook:
  - `md_files/runbooks/snapshot_baseline_runbook_v1_2026-02-20.md`
- Device online E2E runbook:
  - `md_files/runbooks/device_online_e2e_runbook_v1_2026-02-20.md`

### 11.2 Phase 2 delivered
- Agentic runner:
  - `scripts/agentic-ui-explore.sh`
  - `Tests/matrix/agentic_ui_scenarios_v1.json`
- Anomaly schema:
  - `md_files/schemas/agentic_anomaly_report.schema.json`
  - `scripts/validate_agentic_anomaly_report.py`
- replay artifacts:
  - selected scenarios, replay env/script, screenshots, logs, anomaly report

### 11.3 Phase 3 delivered
- Auto-triage loop:
  - `scripts/agentic-repair-loop.sh`
- Outputs:
  - minimal repro test stub
  - repro command
  - repair report
  - PR draft markdown

### 11.4 CI rollout
- `.github/workflows/fullstack_verify_deep.yml`
  - deep/nightly: UI matrix lane enabled
  - `agentic-exploration` job added as non-blocking lane
  - `device-readiness` は reusable device workflow 呼び出しで PR/merge_group の対象SHAを直接検証
