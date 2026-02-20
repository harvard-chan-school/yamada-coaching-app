# Required Checks (Merge Queue)

This repository is expected to use branch protection + merge queue with these checks:

- `fullstack-verify-fast`
- `fullstack-verify-deep`
- `device-readiness`

`fullstack-verify-nightly` is a monitoring lane and should stay optional.
`device-readiness` runs the physical-device lane against the same PR/merge-group SHA via reusable workflow (`fullstack_verify_device.yml`), so no stale-main proxy is used.
`fullstack-verify-device` remains available as `schedule`/`workflow_dispatch` for standalone monitoring.

Apply command (GitHub settings automation):

```bash
make configure-required-checks
# or
./scripts/configure_required_checks.sh harvard-chan-school/yamada-coaching-app main
./scripts/configure_merge_queue_ruleset.sh harvard-chan-school/yamada-coaching-app main
```

Prerequisite:
- Merge queue rule requires organization-owned repository + merge queue support.
