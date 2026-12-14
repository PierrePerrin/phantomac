#!/usr/bin/env bash
# Compiles the app and its tests for the simulator, unsigned (macOS + Xcode).
# Without a Mac, run the "Build & test" workflow instead (Docs/CI.md).
#   scripts/build.sh            # Debug, app + test bundles (build-for-testing)
#   scripts/build.sh --release  # Release configuration, app only
set -euo pipefail
source "$(dirname "$0")/env.sh"
require_macos

CONFIG=Debug
ACTION=build-for-testing
if [[ "${1:-}" == "--release" ]]; then
  CONFIG=Release
  ACTION=build
fi

scripts/generate.sh
mkdir -p build
set -o pipefail
xcodebuild "${ACTION}" \
  -project "${APP_TARGET}.xcodeproj" \
  -scheme "${APP_TARGET}" \
  -configuration "${CONFIG}" \
  -destination "generic/platform=iOS Simulator" \
  -derivedDataPath build/DerivedData \
  -skipMacroValidation \
  CODE_SIGNING_ALLOWED=NO \
  2>&1 | tee build/build.log | pretty \
  || { echo; echo "Errors:"; grep -E ": (error|fatal error): " build/build.log | sort -u | head -50; exit 1; }
echo "✅ ${APP_TARGET} compiles (${CONFIG})."
