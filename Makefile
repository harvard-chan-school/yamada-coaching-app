.PHONY: generate build test clean lint format verify screenshot run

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

# Lint (requires SwiftLint)
lint:
	swiftlint lint --strict YamadaCoachApp/

# Format (requires swift-format)
format:
	swift-format format --in-place --recursive YamadaCoachApp/ Tests/

# Boris verification loop (generate → build → test)
verify:
	./scripts/build.sh verify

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
