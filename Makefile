.PHONY: generate build test clean lint format verify fullstack-verify fullstack-verify-deep screenshot run bootstrap-tools lint-baseline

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

# Install optional developer tools (SwiftLint) and validate toolchain format support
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

# Deep fullstack verification (same checks + flake detection via repeated runs)
fullstack-verify-deep:
	FULLSTACK_ITERATIONS=3 FULLSTACK_STATEFUL=1 FULLSTACK_STATEFUL_EXAMPLES=20 FULLSTACK_STATEFUL_STEPS=25 ./scripts/fullstack-verify.sh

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
