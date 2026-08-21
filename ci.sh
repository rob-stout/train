#!/usr/bin/env bash
# Lane 0 verification gate (PLAN.md §3 T0.1, §7 M0):
#   - xcodebuild build succeeds for both app schemes (Train, TrainWatch) on
#     iPhone + Watch simulators.
#   - swift test / xcodebuild test passes for every SPM package
#     (TrainCore, TrainAlgorithms, TrainMetricViews, TrainWorkoutEngine,
#     TrainStacksKit), plus each app scheme's own test target (TrainTests,
#     TrainWatchTests — integration-seam adapters that don't live in any
#     package).
#
# Regenerates the Xcode project from project.yml first (XcodeGen is the
# source of truth — the .xcodeproj itself isn't committed).
set -euo pipefail
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$REPO_ROOT"

log() { printf '\n\033[1;34m==> %s\033[0m\n' "$1"; }
fail() { printf '\033[1;31mFAILED: %s\033[0m\n' "$1" >&2; exit 1; }

# Prefer xcbeautify if it's installed, otherwise pass raw xcodebuild output through.
filtered() {
  if command -v xcbeautify >/dev/null 2>&1; then
    xcbeautify
  else
    cat
  fi
}

command -v xcodegen >/dev/null 2>&1 || fail "xcodegen not found (brew install xcodegen)"
command -v jq >/dev/null 2>&1 || fail "jq not found (brew install jq)"

# Pick an available simulator UDID for a runtime + name substring, rather
# than hardcoding a UDID that won't exist on another machine.
pick_simulator_udid() {
  local runtime_substring="$1" name_substring="$2"
  xcrun simctl list devices available -j \
    | jq -r --arg runtime "$runtime_substring" --arg name "$name_substring" '
        .devices
        | to_entries[]
        | select(.key | contains($runtime))
        | .value[]
        | select(.name | contains($name))
        | .udid
      ' \
    | head -n 1
}

IOS_SIM_UDID=$(pick_simulator_udid "com.apple.CoreSimulator.SimRuntime.iOS" "iPhone")
WATCH_SIM_UDID=$(pick_simulator_udid "com.apple.CoreSimulator.SimRuntime.watchOS" "Watch")

[[ -n "$IOS_SIM_UDID" ]] || fail "no available iOS simulator found"
[[ -n "$WATCH_SIM_UDID" ]] || fail "no available watchOS simulator found"

log "Using iOS simulator $IOS_SIM_UDID"
log "Using watchOS simulator $WATCH_SIM_UDID"

log "xcodegen generate"
xcodegen generate

# Design tokens are generated from DesignTokens.json — assert the committed
# DesignTokens.Generated.swift matches, so a hand-edit of the generated file or
# a forgotten regenerate fails here rather than silently diverging from the JSON.
log "design tokens: checking generated file is in sync"
swift "$REPO_ROOT/tools/gen-tokens.swift" --check \
  || fail "design tokens out of sync — run: swift tools/gen-tokens.swift"

run_package_tests() {
  local package_dir="$1" scheme="$2" destination="$3"
  log "swift package tests: $scheme ($destination)"
  (cd "$REPO_ROOT/$package_dir" && xcodebuild test -scheme "$scheme" -destination "$destination") | filtered
}

run_package_tests "Packages/TrainCore" "TrainCore" "platform=iOS Simulator,id=$IOS_SIM_UDID"
run_package_tests "Packages/TrainCore" "TrainCore" "platform=watchOS Simulator,id=$WATCH_SIM_UDID"
run_package_tests "Packages/TrainAlgorithms" "TrainAlgorithms" "platform=iOS Simulator,id=$IOS_SIM_UDID"
run_package_tests "Packages/TrainMetricViews" "TrainMetricViews" "platform=iOS Simulator,id=$IOS_SIM_UDID"
run_package_tests "Packages/TrainWorkoutEngine" "TrainWorkoutEngine" "platform=watchOS Simulator,id=$WATCH_SIM_UDID"
run_package_tests "Packages/TrainStacksKit" "TrainStacksKit" "platform=iOS Simulator,id=$IOS_SIM_UDID"

log "xcodebuild build: Train (iOS scheme, embeds TrainWatch + complications)"
xcodebuild build -project Train.xcodeproj -scheme Train \
  -destination "platform=iOS Simulator,id=$IOS_SIM_UDID" | filtered

log "xcodebuild test: Train (TrainTests — Lane 4 bulk-apply semantics etc.)"
xcodebuild test -project Train.xcodeproj -scheme Train \
  -destination "platform=iOS Simulator,id=$IOS_SIM_UDID" | filtered

log "xcodebuild build: TrainWatch (watchOS scheme)"
xcodebuild build -project Train.xcodeproj -scheme TrainWatch \
  -destination "platform=watchOS Simulator,id=$WATCH_SIM_UDID" | filtered

log "xcodebuild test: TrainWatch (TrainWatchTests — integration-seam adapters)"
xcodebuild test -project Train.xcodeproj -scheme TrainWatch \
  -destination "platform=watchOS Simulator,id=$WATCH_SIM_UDID" | filtered

log "All Lane 0 verification gates passed."
