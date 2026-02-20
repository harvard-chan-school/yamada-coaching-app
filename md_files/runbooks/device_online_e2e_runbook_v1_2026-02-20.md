# Device Online E2E Runbook v1 (2026-02-20)

## 1. Purpose
- 実機オンラインE2E（APNs/Live Activity/lifecycle連携）を、セッションをまたいで同じ条件で再現できるようにする。
- PR/merge queue の required check（`device-readiness`）と同じ実行面をローカルでも再現可能にする。

## 2. Preconditions
- iPhone 実機が Mac に接続済み（unlocked / trust済み / Developer Mode有効）。
- backend repo がローカルにある（既定: `/Users/odasoya/yamada_coaching_backend`）。
- `jq`, `xcrun`, `python3` が利用可能。
- 複数端末接続時は明示指定する:
  - `XCODE_DEVICE_DESTINATION='platform=iOS,id=<UDID>'` または `DEVICE_TARGET_UDID=<UDID>`

## 3. Local deterministic execution
```bash
cd /Users/odasoya/yamada_coaching_app
FULLSTACK_KEEP_TMP=1 \
XCODE_DEVICE_DESTINATION='platform=iOS,id=<UDID>' \
DEVICE_E2E_ITERATIONS=1 \
DEVICE_E2E_APNS_MODE=mock \
DEVICE_E2E_RUN_CONTRACT=1 \
DEVICE_E2E_ROUTE_SCREEN=log \
./scripts/fullstack-verify-device.sh
```

## 4. CI execution model
- Required check `device-readiness` は `fullstack_verify_deep.yml` から reusable workflow として `fullstack_verify_device.yml` を呼び出す。
- これにより PR / merge_group の対象SHAで実機レーンが実行される（main鮮度の代理判定は使わない）。
- `fullstack_verify_device.yml` の `schedule` / `workflow_dispatch` は監視・手動再実行用に継続。

## 5. Artifacts (must keep for handover)
- `.fullstack_tmp.device.*/artifacts/device-e2e-metadata.env`
- `.fullstack_tmp.device.*/artifacts/device-inventory.json`
- `.fullstack_tmp.device.*/artifacts/repro-command.sh`
- `.fullstack_tmp.device.*/artifacts/ios-device-live-api-it*.xcresult`
- `.fullstack_tmp.device.*/artifacts/ios-device-apns-it*.xcresult`
- `.fullstack_tmp.device.*/artifacts/apns-outbox-it*.json`

## 6. Failure triage
- UI automation unavailable:
  - 既定は fail（`DEVICE_E2E_ENFORCE_UI_AUTOMATION=1`）
  - root fixなしで `=0` に下げない（ローカル一時デバッグ時のみ）
- 複数端末接続エラー:
  - 端末指定を追加して再実行（自動選択に依存しない）
- 再現:
  - artifact の `repro-command.sh` をベースに同条件で再実行

## 7. Session handover minimum
- handover には最低限以下を残す:
  - 使用端末UDID（`device-e2e-metadata.env` の `DESTINATION_DEVICE_UDID`）
  - 実行コマンド（`repro-command.sh` 参照）
  - 失敗した lane と xcresult パス
  - backend log / outbox JSON の場所
