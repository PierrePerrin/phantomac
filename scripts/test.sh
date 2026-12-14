#!/usr/bin/env bash
# Runs the tests on a simulator (macOS + Xcode).
# Without a Mac, run the "Build & test" workflow instead (Docs/CI.md).
#   scripts/test.sh          # unit tests (HelloWorldTests)
#   scripts/test.sh ui       # UI tests (HelloWorldUITests, without ScreenshotTests)
#   scripts/test.sh all      # both
# SIMULATOR="iPhone 17 Pro" picks a device by name; default: the newest iPhone Pro.
set -euo pipefail
source "$(dirname "$0")/env.sh"
require_macos

WHAT="${1:-unit}"
only=()
case "${WHAT}" in
  unit) only=(-only-testing:"${APP_TARGET}Tests") ;;
  ui) only=(-only-testing:"${APP_TARGET}UITests") ;;
  all) ;;
  *) sed -n '2,7p' "$0"; exit 2 ;;
esac

scripts/generate.sh
if [[ -n "${SIMULATOR:-}" ]]; then
  destination="platform=iOS Simulator,name=${SIMULATOR}"
else
  udid="$(python3 scripts/pick_simulator.py iphone)"
  destination="id=${udid%% *}"
fi
echo "Testing (${WHAT}) on ${destination}"

mkdir -p build
rm -rf build/TestResults.xcresult
set -o pipefail
xcodebuild test \
  -project "${APP_TARGET}.xcodeproj" \
  -scheme "${APP_TARGET}" \
  -configuration Debug \
  -destination "${destination}" \
  -derivedDataPath build/DerivedData \
  -resultBundlePath build/TestResults.xcresult \
  -skipMacroValidation \
  -testLanguage en -testRegion US \
  ${only[@]+"${only[@]}"} \
  CODE_SIGNING_ALLOWED=NO \
  2>&1 | tee build/test.log | pretty \
  || {
    echo; echo "Failures:"
    grep -E "recorded an issue|failed after|error: -\[|XCTAssert|: error: " build/test.log | sort -u | head -100
    exit 1
  }
echo "✅ Tests passed (${WHAT})."
