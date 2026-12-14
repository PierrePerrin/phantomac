#!/usr/bin/env bash
# Generates <APP_TARGET>.xcodeproj from project.yml with the settings in app.env.
# The .xcodeproj is git-ignored: never edit it, edit project.yml and run this again.
#   scripts/generate.sh
set -euo pipefail
source "$(dirname "$0")/env.sh"

if ! command -v xcodegen >/dev/null 2>&1; then
  if is_macos && command -v brew >/dev/null 2>&1; then
    brew install xcodegen
  else
    echo "XcodeGen is not installed (macOS: brew install xcodegen)." >&2
    echo "On Linux you don't need it: CI generates the project on its Mac runner." >&2
    exit 3
  fi
fi

xcodegen generate --quiet
echo "Generated ${APP_TARGET}.xcodeproj (${APP_BUNDLE_ID} ${APP_VERSION})."
