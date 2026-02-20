.PHONY: generate build test clean lint format verify fullstack-verify fullstack-verify-fast fullstack-verify-deep fullstack-verify-nightly fullstack-verify-device ui-matrix-refresh ui-matrix-verify agentic-explore agentic-repair-loop screenshot run bootstrap-tools lint-baseline sync-openapi-contract configure-required-checks

SCHEME = YamadaCoachApp
PROJECT = YamadaCoachApp.xcodeproj

# Generate Xcode project from project.yml
generate:
	xcodegen generate

# Build the app
build:
	./scripts/build.sh build

# Build (quiet mode - errors only)
build-quiet:
	./scripts/build.sh build --quiet

# Run tests (unit + snapshot)
test:
	./scripts/build.sh test

# Clean build artifacts
clean:
	./scripts/build.sh clean

# Lint (toolchain-safe: swift-format lint + optional SwiftLint)
lint:
	./scripts/lint.sh

# Format with the active Xcode toolchain's swift-format
format:
	./scripts/format.sh

# Install optional developer tools (SwiftLint, ShellCheck) and validate toolchain format support
bootstrap-tools:
	./scripts/bootstrap-tools.sh

# Refresh SwiftLint baseline from current violations
lint-baseline:
	./scripts/update-swiftlint-baseline.sh

# Boris verification loop (generate → build → test)
verify:
	./scripts/build.sh verify

# Fullstack verification (backend live + frontend live integration tests)
fullstack-verify:
	./scripts/fullstack-verify.sh

# Fast fullstack shard (deterministic quick checks)
fullstack-verify-fast:
	FULLSTACK_ITERATIONS=1 FULLSTACK_STATEFUL=0 FULLSTACK_FAULT_PROFILES=1 ./scripts/fullstack-verify.sh

# Deep fullstack verification (same checks + flake detection via repeated runs)
fullstack-verify-deep:
	FULLSTACK_ITERATIONS=3 FULLSTACK_STATEFUL=1 FULLSTACK_STATEFUL_EXAMPLES=20 FULLSTACK_STATEFUL_STEPS=25 FULLSTACK_FAULT_PROFILES=1 FULLSTACK_UI_MATRIX=1 FULLSTACK_UI_MATRIX_MAX_CASES=12 ./scripts/fullstack-verify.sh

# Nightly fullstack shard (longer deterministic soak within simulator/CI bounds)
fullstack-verify-nightly:
	FULLSTACK_ITERATIONS=5 FULLSTACK_STATEFUL=1 FULLSTACK_STATEFUL_EXAMPLES=35 FULLSTACK_STATEFUL_STEPS=35 FULLSTACK_FAULT_PROFILES=1 FULLSTACK_UI_MATRIX=1 FULLSTACK_UI_MATRIX_MAX_CASES=0 ./scripts/fullstack-verify.sh

# Regenerate committed UI pairwise matrix from dimensions (Phase 1)
ui-matrix-refresh:
	python3 ./scripts/generate_ui_pairwise_matrix.py --dimensions ./Tests/matrix/ui_state_dimensions.json --out ./Tests/matrix/ui_state_matrix.json

# Execute deterministic UI pairwise matrix verification
ui-matrix-verify:
	./scripts/ui-matrix-verify.sh

# Agentic simulator exploration (Phase 2)
agentic-explore:
	./scripts/agentic-ui-explore.sh

# Agentic auto-triage and repair scaffold (Phase 3)
agentic-repair-loop:
	./scripts/agentic-repair-loop.sh

# Device-only fullstack shard (Stage B T179: APNs/Live Activity E2E)
fullstack-verify-device:
	./scripts/fullstack-verify-device.sh

# Sync backend OpenAPI contract snapshot and regenerate operation catalog
sync-openapi-contract:
	./scripts/sync_openapi_contract.sh

# Configure required checks in GitHub branch protection (app + backend repos)
configure-required-checks:
	./scripts/configure_required_checks_all.sh

# Take screenshot of current simulator state
screenshot:
	./scripts/sim.sh screenshot

# Full cycle: build → install → launch (with mock data) → screenshot
run:
	./scripts/sim.sh full-cycle home

# Run on specific screen (usage: make run-screen SCREEN=chat)
run-screen:
	./scripts/sim.sh full-cycle $(SCREEN)

# Show simulator status
sim-status:
	./scripts/sim.sh status
