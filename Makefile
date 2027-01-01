.PHONY: orbit-shots config build test icon mark-svg check-mark-svg fonts screenshots ui-shots lint check-entitlements check-auth-entry check-ci-warnings check-workflow-expressions check-workflow-runners strings style format archive trackers release focused-shots shard-weights

# Ryft.xcodeproj is the source of truth (CLAUDE.md): change targets, capabilities
# and packages in Xcode itself.

# Local xcconfigs from the examples (both include the committed Production.xcconfig).
config: Config/Debug.xcconfig Config/Release.xcconfig
Config/%.xcconfig:
	cp $@.example $@

# One DerivedData for build, strings and screenshots (CI uses the same path).
DERIVED := build/DerivedData

build: config
	xcodebuild -scheme Ryft -destination 'generic/platform=iOS Simulator' -derivedDataPath $(DERIVED) build

test: config ensure-fonts
	xcodebuild -scheme Ryft -testPlan Unit -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
		-derivedDataPath $(DERIVED) test

# Both SVG marks compile the geometry the app draws.
MARK_SOURCES := Ryft/Design/RyftMark.swift Ryft/Design/Ryft/RyftPixelR.swift
ICON_SOURCES := scripts/icon-spec.swift Ryft/Design/Ryft/RyftPixelR.swift

.build/render-icon: scripts/render-icon.swift $(ICON_SOURCES)
	mkdir -p .build
	swiftc -parse-as-library -o $@ $^

.build/mark-svg: scripts/mark-svg.swift $(MARK_SOURCES)
	mkdir -p .build
	swiftc -parse-as-library -o $@ $^

# Install the approved PNGs from docs/brand/ryft/AppIcon.appiconset.
icon:
	sh scripts/direction-app-icons.sh

# Generate design/ryft-mark.svg and design/ryft-r.svg.
mark-svg: .build/mark-svg
	.build/mark-svg

check-mark-svg: .build/mark-svg
	.build/mark-svg --check

# Hosted layout tests measure the bundled faces. Fetch them once per worktree, as CI does.
.PHONY: ensure-fonts
ensure-fonts:
	@for weight in Light Regular Medium Bold; do \
		test -s Ryft/Resources/Fonts/Satoshi-$$weight.otf || { $(MAKE) fonts || exit 1; break; }; \
	done

fonts:
	scripts/fetch-fonts.sh

screenshots:
	scripts/screenshots.sh

# The training import's screens rendered from the preview mocks (RyftTests/Import/ImportScreenshotTests.swift), in
# English, as PNGs in build/ui-shots/<screen>-<state>-<lang>-<light|dark>-<default|ax3|ax5>.png.
# Not the App Store shots (`make screenshots`). Runs on a throwaway simulator of SHOT_DEVICE (deleted afterwards).
# Another device type: make ui-shots SHOT_DEVICE='iPhone 17'
SHOT_DEVICE ?= iPhone 18 Pro
UI_SHOTS := build/ui-shots

ui-shots: config
	sh scripts/ui-shots.sh '$(SHOT_DEVICE)' $(UI_SHOTS) $(DERIVED)

.PHONY: direction-icons direction-strings direction-shots direction-live-shots
direction-icons:
	python3 scripts/direction-icons.py

direction-strings:
	python3 scripts/direction-strings.py

direction-shots: config
	sh scripts/direction-shots.sh "$(DERIVED)"

# Override per package: LIVE_SHOTS_TESTS (the -only-testing flags), LIVE_SHOTS_DEST, LIVE_SHOTS_DIR.
LIVE_SHOTS_DIR ?= $(CURDIR)/build/scratch/shots
LIVE_SHOTS_LANG ?= en
LIVE_SHOTS_DEST ?= platform=iOS Simulator,name=iPhone 18 Pro
LIVE_SHOTS_TESTS ?= '-only-testing:RyftTests/DirectionLiveHostedTests/capturesLivePackageB()' \
	'-only-testing:RyftTests/DirectionLiveHostedTests/capturesLiveOnboarding(_:)'
direction-live-shots:
	mkdir -p "$(LIVE_SHOTS_DIR)"
	TEST_RUNNER_RYFT_DIRECTION_LIVE_SHOTS_DIR="$(LIVE_SHOTS_DIR)" TEST_RUNNER_RYFT_SHOT_LANG="$(LIVE_SHOTS_LANG)" \
		xcodebuild test-without-building -scheme Ryft -testPlan Unit -derivedDataPath build/DerivedData \
		-destination '$(LIVE_SHOTS_DEST)' -testLanguage en -testRegion US $(LIVE_SHOTS_TESTS)

# The string catalog from the last build's extracted strings (what Xcode does on build;
# for sessions without it). Then `make lint` checks the catalogs.
strings: build
	python3 scripts/sync-strings.py --derived-data $(DERIVED)

# String catalogs complete in English and German, nothing stale; the bundled tracker catalog current; the GPS
# fixture tracks match scripts/make-tracks.py; the built-in exercise snapshot matches the platform's seed (only
# where ../plattform is checked out); the import's source-key golden file agrees with an independent fold (ADR 0007);
# the mark's SVG matches the Swift geometry (needs swiftc, i.e. macOS); no retired colour or button in the app, the widget
# or Shared/, no misplaced amber or coral in Train, My Day, Activities and the Journal card, and Volt only in its marks
# (scripts/check-accent-use.py, with its own self-test).
lint: check-sentry-dsyms check-entitlements check-auth-entry check-mark-svg check-ci-warnings check-workflow-expressions check-workflow-runners
	# Every xcodebuild in the Makefile, scripts/ and the workflows builds into its own -derivedDataPath, never the global
	# DerivedData (each make lint once left 3.9 GB there, 2026-12-11).
	python3 scripts/check-derived-data.py
	python3 scripts/test_check_derived_data.py
	# Catch missing contract model dependencies without the platform checkout.
	sh scripts/contract/run.sh --typecheck
	python3 scripts/direction-icons.py --check
	python3 scripts/direction-strings.py --check
	python3 scripts/lint-strings.py
	python3 scripts/check-shared-types.py
	python3 scripts/check-accent-use.py --self-test
	python3 scripts/direction-compare.py --self-test
	python3 scripts/check-rounding.py --self-test
	python3 scripts/testflight.py --self-test
	python3 scripts/ci-test-times.py --self-test
	python3 scripts/ci-shards.py --self-test
	python3 scripts/coverage-union.py --self-test
	sh -n scripts/adhoc-sign-archive.sh
	sh -n scripts/ci-test.sh
	sh -n scripts/ci-simulator-cleanup.sh
	sh scripts/ci-simulator-cleanup.sh --self-test
	# CI_RAM_GIB=48: the parallel shards, whatever this machine's RAM (the serial ones: scripts/ci-lint-cases.sh).
	CI_TEST_DRY_RUN=1 CI_RAM_GIB=48 UNIT_SHARDS=3 UI_WORKERS=3 UI_MODE=shards GITHUB_ENV= GITHUB_RUN_ID= CI_SIM_NAME= \
		sh scripts/ci-test.sh devices > /dev/null
	products=$$(mktemp -d) && touch "$$products/Ryft_Unit_x.xctestrun" "$$products/Ryft_UISmoke_x.xctestrun" && \
		CI_TEST_DRY_RUN=1 CI_RAM_GIB=48 CI_TEST_PRODUCTS="$$products" CI_TEST_OUT="$$products/build" UNIT_SHARDS=3 UI_WORKERS=3 UI_MODE=shards \
		UNIT_DEVICES="u1 u2 u3" UI_DEVICES="i1 i2 i3" GITHUB_STEP_SUMMARY= sh scripts/ci-test.sh run | grep 'ci-test: | ui-3 | 1 / 1 | passed' > /dev/null; \
		status=$$?; rm -rf "$$products"; exit $$status
	# UI_START=after-unit: UI smoke starts only once every unit shard has its result.
	products=$$(mktemp -d) && touch "$$products/Ryft_Unit_x.xctestrun" "$$products/Ryft_UISmoke_x.xctestrun" && \
		CI_TEST_DRY_RUN=1 CI_RAM_GIB=48 CI_TEST_PRODUCTS="$$products" CI_TEST_OUT="$$products/build" UNIT_SHARDS=2 UI_WORKERS=2 UI_MODE=shards \
		UI_START=after-unit UNIT_DEVICES="u1 u2" UI_DEVICES="i1 i2" GITHUB_STEP_SUMMARY= sh scripts/ci-test.sh run > "$$products/out.txt"; \
		status=$$?; units=$$(grep -n 'Unit-2.xcresult' "$$products/out.txt" | cut -d: -f1 | head -1); \
		start=$$(grep -n 'unit shards done after' "$$products/out.txt" | cut -d: -f1); \
		uis=$$(grep -n 'UISmoke-1.xcresult' "$$products/out.txt" | cut -d: -f1 | head -1); \
		if [ $$status -eq 0 ] && [ -n "$$start" ] && [ "$$units" -lt "$$start" ] && [ "$$start" -lt "$$uis" ] && \
			grep -q 'ci-test: | ui-2 | 1 / 1 | passed' "$$products/out.txt"; then status=0; else cat "$$products/out.txt"; status=1; fi; \
		rm -rf "$$products"; exit $$status
	# CI_ONLY (the free pool's job per process): only that process starts, on the one device, and nothing is merged.
	products=$$(mktemp -d) && touch "$$products/Ryft_Unit_x.xctestrun" "$$products/Ryft_UISmoke_x.xctestrun" && \
		CI_TEST_DRY_RUN=1 CI_TEST_PRODUCTS="$$products" CI_TEST_OUT="$$products/build" UNIT_SHARDS=3 UI_WORKERS=1 UI_MODE=shards \
		CI_ONLY=unit-2 UNIT_DEVICES="m1" UI_DEVICES="m1" GITHUB_STEP_SUMMARY= sh scripts/ci-test.sh run > "$$products/out.txt"; \
		status=$$?; \
		if [ $$status -eq 0 ] && grep -q 'Unit-2.xcresult' "$$products/out.txt" && ! grep -qE 'Unit-[13].xcresult|UISmoke|merge' "$$products/out.txt" && \
			grep -q 'ci-test: | unit-2 | 1 / 1 | passed' "$$products/out.txt"; then status=0; else cat "$$products/out.txt"; status=1; fi; \
		rm -rf "$$products"; exit $$status
	products=$$(mktemp -d) && touch "$$products/Ryft_Unit_x.xctestrun" "$$products/Ryft_UISmoke_x.xctestrun" && \
		CI_TEST_DRY_RUN=1 CI_TEST_PRODUCTS="$$products" CI_TEST_OUT="$$products/build" UNIT_SHARDS=3 UI_WORKERS=1 UI_MODE=shards \
		CI_ONLY=ui-1 UNIT_DEVICES="m1" UI_DEVICES="m1" GITHUB_STEP_SUMMARY= sh scripts/ci-test.sh run > "$$products/out.txt"; \
		status=$$?; \
		if [ $$status -eq 0 ] && grep -q 'UISmoke-1.xcresult' "$$products/out.txt" && ! grep -qE 'Unit-[0-9].xcresult|merge' "$$products/out.txt" && \
			grep -q 'ci-test: | ui-1 | 1 / 1 | passed' "$$products/out.txt"; then status=0; else cat "$$products/out.txt"; status=1; fi; \
		rm -rf "$$products"; exit $$status
	out=$$(CI_TEST_DRY_RUN=1 CI_ONLY=unit-2 UNIT_SHARDS=3 UI_WORKERS=1 UI_MODE=shards GITHUB_ENV= GITHUB_RUN_ID= CI_SIM_NAME= \
		sh scripts/ci-test.sh devices) && echo "$$out" | grep -q 'UNIT_DEVICES=dry-main$$' && echo "$$out" | grep -q 'UI_DEVICES=dry-main$$' && \
		! echo "$$out" | grep -qE ' (unit|ui)-[0-9]' || { echo "$$out"; echo "CI_ONLY: one device, no shard devices"; exit 1; }
	python3 scripts/ci-shard-check.py self-test
	sh -n scripts/ci-fake-xcrun.sh
	sh -n scripts/ci-simctl-shutdown.sh
	sh -n scripts/ci-lint-cases.sh
	# ci-test.sh and the simulator cleanup against fakes (no simulator, never the checkout's build/): every assigned
	# test ran or the shard is red, the shards split the plan exactly once, a retry only for a start without tests and
	# with its first bundle kept, the cleanup only of the job's own devices and of runs without a live lock.
	sh scripts/ci-lint-cases.sh
	python3 scripts/check-accent-use.py
	python3 scripts/check-rounding.py
	python3 scripts/trackers.py --self-test
	python3 scripts/trackers.py --check
	python3 scripts/make-tracks.py --check
	python3 scripts/builtin-exercises.py --check
	python3 scripts/import-fold-check.py

shard-weights:
	python3 scripts/ci-shards.py --refresh $(TIMES) --out scripts/ci-shard-weights.json

# The tracker catalog's bundled copy: Content/trackers.json into its generated region at the end of
# Ryft/Health/HealthKitManager+Status.swift (ADR 0002). Run after editing the JSON.
trackers:
	python3 scripts/trackers.py --write

# The build log's warning check (ios.yml → Build for testing) against fixtures: StoreKitTest's SDK deprecation alone
# passes, a deprecation in a repository header fails.
check-ci-warnings:
	sh scripts/ci-warnings.sh scripts/fixtures/ci-warnings/storekit-sdk-only.log > /dev/null
	if sh scripts/ci-warnings.sh scripts/fixtures/ci-warnings/repository-deprecation.log > /dev/null; then \
		echo "ci-warnings.sh passed a log with a repository warning"; exit 1; fi

# No ${{ … }} inside a run: script in the workflows and actions: values go through the step's env:. The fixtures: one
# file passes, one fails with exactly its three expressions.
check-workflow-expressions:
	python3 scripts/check-workflow-expressions.py
	python3 scripts/check-workflow-expressions.py scripts/fixtures/workflow-expressions/pass.yml > /dev/null
	out=$$(python3 scripts/check-workflow-expressions.py scripts/fixtures/workflow-expressions/fail.yml); status=$$?; \
		n=$$(printf '%s\n' "$$out" | grep -c 'inside run:'); \
		if [ $$status -ne 1 ] || [ "$$n" -ne 3 ]; then \
			printf '%s\n' "$$out"; echo "check-workflow-expressions: fail.yml gave status $$status, $$n findings (want 1, 3)"; exit 1; fi

# A job that uses secrets on a self-hosted runner carries ryft-release (only the MacBook has it; docs/CI.md → Runners).
# The fixtures: one file passes, one fails with exactly its three jobs.
check-workflow-runners:
	python3 scripts/check-workflow-runners.py
	python3 scripts/check-workflow-runners.py scripts/fixtures/workflow-runners/pass.yml > /dev/null
	out=$$(python3 scripts/check-workflow-runners.py scripts/fixtures/workflow-runners/fail.yml); status=$$?; \
		n=$$(printf '%s\n' "$$out" | grep -c 'without ryft-release'); \
		if [ $$status -ne 1 ] || [ "$$n" -ne 3 ]; then \
			printf '%s\n' "$$out"; echo "check-workflow-runners: fail.yml gave status $$status, $$n findings (want 1, 3)"; exit 1; fi

# Every key in Ryft.entitlements has a capability; no empty arrays (CLAUDE.md → signing).
check-entitlements:
	python3 scripts/check-entitlements.py
	python3 scripts/check-entitlements.py --self-test
	python3 scripts/check-entitlements-signed.py --self-test
	python3 scripts/test_check_entitlements_signed.py
	python3 scripts/check-embedded-extensions.py
	python3 scripts/check-embedded-extensions.py --self-test

# Release resolves to RYFT_AUTH_ENTRY = social even with a stale local Config/Release.xcconfig, and the compile guard
# fails any other Release build (RFT-195, docs/AUTH_ROLLOUT.md).
check-auth-entry: config
	sh scripts/check-release-auth-entry.sh

.PHONY: check-sentry-dsyms
check-sentry-dsyms:
	sh scripts/check-sentry-dsyms.sh

# SwiftFormat (check only) and SwiftLint (fails on errors), the pinned versions CI uses.
style:
	sh scripts/install-tools.sh
	.build/tools/swiftformat --lint .
	.build/tools/swiftlint lint --quiet

format:
	sh scripts/install-tools.sh
	.build/tools/swiftformat .

# A local Release archive (symbols, the paid team's distribution signing). TestFlight
# uploads can come from here or from CI (docs/CI.md): both number builds with
# scripts/build-number.sh (UTC yyyyMMdd.HHmmss), so numbers only go up either way.
# The version is VERSION, raised by `make release`.
ARCHIVE := build/Ryft.xcarchive
BUILD_NUMBER ?= $(shell sh scripts/build-number.sh)
VERSION := $(shell tr -d '[:space:]' < VERSION)
archive: config lint
	@for f in Light Regular Medium Bold; do test -f Ryft/Resources/Fonts/Satoshi-$$f.otf || \
		{ echo "Satoshi-$$f.otf missing: run make fonts (otherwise the build falls back to SF Pro Rounded)"; exit 1; }; done
	xcodebuild -scheme Ryft -configuration Release -destination 'generic/platform=iOS' -derivedDataPath $(DERIVED) \
		-archivePath $(ARCHIVE) CURRENT_PROJECT_VERSION=$(BUILD_NUMBER) MARKETING_VERSION=$(VERSION) \
		-allowProvisioningUpdates archive
	sh scripts/check-release-auth-entry.sh --archive $(ARCHIVE)
	xcodebuild -exportArchive -archivePath $(ARCHIVE) -exportPath build/export \
		-exportOptionsPlist scripts/ExportOptions.plist -allowProvisioningUpdates
	@echo "Upload build/export/Ryft.ipa with Xcode Organizer or: xcrun altool --upload-app -f build/export/Ryft.ipa -t ios"

# A new version through a pull request (main's ruleset takes nothing else): from a clean, up-to-date main,
# `make release BUMP=patch|minor|major` or `make release VERSION=1.4.0` opens the PR `release: X.Y.Z`; after its
# merge, release.yml tags vX.Y.Z and uploads it to TestFlight (docs/CI.md). DRY_RUN=1 stops before the push.
release:
	@DRY_RUN='$(DRY_RUN)' sh scripts/release.sh $(if $(filter command line,$(origin VERSION)),$(VERSION),$(BUMP))

# The OrbitGauge's screenshots (light and dark) and the contrast numbers into build/orbit-shots/, for the design note
# (docs/work/2026-10-29-orbit-gauge/design.md). Runs the two Orbit test suites on the simulator named by ORBIT_DEVICE.
ORBIT_DEVICE ?= iPhone 17
ORBIT_SHOTS := $(abspath build/orbit-shots)
orbit-shots: config
	mkdir -p $(ORBIT_SHOTS)
	TEST_RUNNER_ORBIT_SHOTS_DIR=$(ORBIT_SHOTS) xcodebuild -scheme Ryft -destination 'platform=iOS Simulator,name=$(ORBIT_DEVICE)' \
		-derivedDataPath $(DERIVED) -only-testing:RyftTests/OrbitGaugeShotsTests -only-testing:RyftTests/OrbitGaugeContrastTests \
		-only-testing:RyftTests/OrbitGaugeGeometryTests test

# The Focused session's screens from the preview mocks (light and dark, 390 and 320 pt, XL and AX3 for the main ones, each of
# the fourth column's modes as column-<mode>) as PNGs
# in FOCUSED_SHOTS, for the design note and ui-validator: <screen>-<width>-<scheme>-<text size>.png. Runs one suite of the
# Unit plan on FOCUSED_DESTINATION. Another device: make focused-shots FOCUSED_DESTINATION='id=<udid>'
FOCUSED_DESTINATION ?= name=iPhone 18 Pro
FOCUSED_SHOTS ?= $(abspath build/focused-shots)
focused-shots: config
	mkdir -p $(FOCUSED_SHOTS)
	TEST_RUNNER_FOCUSED_SHOTS_DIR=$(FOCUSED_SHOTS) xcodebuild -scheme Ryft -testPlan Unit -destination 'platform=iOS Simulator,$(FOCUSED_DESTINATION)' \
		-derivedDataPath $(DERIVED) -parallel-testing-enabled NO -only-testing:RyftTests/FocusedSessionShotsTests test

# The glass look (slice D, ADR 0029): every tab from the preview mocks, glass and flat, default and AX3, as PNGs in
# GLASS_SHOTS/<tab>-<glass|flat>-<default|ax3>-<lang>.png. GLASS_LANG only labels the files: set the simulator's own
# language for German (simctl spawn <udid> defaults write -g AppleLanguages; never the Mac's). GLASS_DESTINATION='id=<udid>'
GLASS_DESTINATION ?= name=iPhone 18 Pro
GLASS_LANG ?= en
GLASS_SHOTS ?= $(abspath build/glass-shots)
.PHONY: glass-shots glass-perf
glass-shots: config
	mkdir -p $(GLASS_SHOTS)
	TEST_RUNNER_GLASS_SHOTS_DIR=$(GLASS_SHOTS) TEST_RUNNER_GLASS_SHOTS_LANG=$(GLASS_LANG) xcodebuild -scheme Ryft \
		-testPlan Unit -destination 'platform=iOS Simulator,$(GLASS_DESTINATION)' -derivedDataPath $(DERIVED) \
		-parallel-testing-enabled NO -only-testing:RyftTests/GlassShotsTests test

# Scroll cost with the glass on (Train history, Profile, Fitness): XCTOSSignpostMetric's hitch numbers in the log.
# GLASS_BLUR=material puts the Debug backdrop material under every card.
GLASS_BLUR ?= none
glass-perf: config
	TEST_RUNNER_GLASS_PERF=1 TEST_RUNNER_GLASS_BLUR=$(GLASS_BLUR) xcodebuild -scheme Ryft \
		-destination 'platform=iOS Simulator,$(GLASS_DESTINATION)' -derivedDataPath $(DERIVED) -parallel-testing-enabled NO \
		-only-testing:RyftUITests/GlassScrollPerformanceUITests test

# "What shapes your scores?" and its entries on Today (RFT-194) from the preview mocks, dark, default and AX3, as PNGs in
# GUIDE_SHOTS/<lang>/<screen>-<default|ax3>.png. GUIDE_LANG=de for German. Another device: GUIDE_DESTINATION='id=<udid>'
GUIDE_DESTINATION ?= name=iPhone 18 Pro
GUIDE_LANG ?= en
GUIDE_SHOTS ?= $(abspath build/guide-shots)
.PHONY: test-guide-shots
test-guide-shots: config
	mkdir -p $(GUIDE_SHOTS)/$(GUIDE_LANG)
	TEST_RUNNER_SCORE_GUIDE_SHOTS_DIR=$(GUIDE_SHOTS)/$(GUIDE_LANG) xcodebuild -scheme Ryft -testPlan Unit \
		-destination 'platform=iOS Simulator,$(GUIDE_DESTINATION)' -derivedDataPath $(DERIVED) -parallel-testing-enabled NO \
		-testLanguage $(GUIDE_LANG) -only-testing:RyftTests/ScoreGuideShotsTests test
