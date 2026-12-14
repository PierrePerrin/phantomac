#!/usr/bin/env bash
# App Store screenshots: captures them on simulators, then lays them out for upload
# (macOS + Xcode; without a Mac, run the "Screenshots" workflow).
#
#   scripts/screenshots.sh                              # iPhone + iPad, English
#   scripts/screenshots.sh --languages en,fr            # capture and lay out these languages
#   scripts/screenshots.sh --devices iphone --scenes 01-Hello
#   scripts/screenshots.sh --layout-only                # skip capture, redo dist/asc-upload
#
# Capture: builds the <APP_TARGET>Screenshots scheme once, then runs ScreenshotTests on one
# simulator per device family and language. Raw shots land in screenshots/<family>/<model>/<lang>/.
# Layout: scripts/raw_to_asc.py copies them to dist/asc-upload/<locale>/ for fastlane deliver.
#
# Options: --devices ipad,iphone  --languages en,fr  --models iphone=iphone-17-pro-max
#          --scenes 01-Hello,02-Tipped  --layout-only
set -euo pipefail
source "$(dirname "$0")/env.sh"

DEVICES="ipad,iphone"
LANGUAGES="en"
MODELS=""
SCENES=""
LAYOUT_ONLY=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --devices) DEVICES="$2"; shift 2 ;;
    --languages) LANGUAGES="$2"; shift 2 ;;
    --models) MODELS="$2"; shift 2 ;;
    --scenes) SCENES="$2"; shift 2 ;;
    --layout-only) LAYOUT_ONLY=1; shift ;;
    -h|--help) sed -n '2,15p' "$0"; exit 0 ;;
    *) echo "Unknown option: $1" >&2; exit 2 ;;
  esac
done

locale_for() {
  case "$1" in
    fr*) echo fr_FR ;; es*) echo es_ES ;; de*) echo de_DE ;; it*) echo it_IT ;;
    pt-BR) echo pt_BR ;; ja*) echo ja_JP ;; ko*) echo ko_KR ;;
    zh-Hans) echo zh_CN ;; zh-Hant) echo zh_TW ;; *) echo en_US ;;
  esac
}

# Sets a shut-down simulator's language before it boots, so the status bar matches.
set_simulator_language() {
  local udid="$1" language="$2"
  xcrun simctl shutdown "${udid}" >/dev/null 2>&1 || true
  local prefs="${HOME}/Library/Developer/CoreSimulator/Devices/${udid}/data/Library/Preferences/.GlobalPreferences.plist"
  [[ -f "${prefs}" ]] || return 0
  plutil -replace AppleLanguages -json "[\"${language}\"]" "${prefs}" || true
  plutil -replace AppleLocale -string "$(locale_for "${language}")" "${prefs}" || true
}

if (( ! LAYOUT_ONLY )); then
  require_macos
  scripts/generate.sh
  derived_data="build/ScreenshotDerivedData"
  rm -f "${derived_data}/Build/Products"/*.xctestrun
  mkdir -p build
  echo "Building the ${APP_TARGET}Screenshots scheme..."
  set -o pipefail
  xcodebuild build-for-testing \
    -project "${APP_TARGET}.xcodeproj" \
    -scheme "${APP_TARGET}Screenshots" \
    -destination "generic/platform=iOS Simulator" \
    -derivedDataPath "${derived_data}" \
    -skipMacroValidation \
    CODE_SIGNING_ALLOWED=NO \
    2>&1 | tee build/screenshots-build.log | pretty
  xctestrun="$(find "${derived_data}/Build/Products" -maxdepth 1 -name '*.xctestrun' | head -n 1)"
  [[ -n "${xctestrun}" ]] || { echo "build-for-testing made no .xctestrun file." >&2; exit 1; }

  for family in ${DEVICES//,/ }; do
    found="$(python3 scripts/pick_simulator.py "${family}" "${MODELS}")"
    udid="${found%% *}"
    model="${found#* }"
    echo "== ${family}: ${model} (${udid})"
    for language in ${LANGUAGES//,/ }; do
      set_simulator_language "${udid}" "${language}"
      xcrun simctl boot "${udid}" 2>/dev/null || true
      xcrun simctl bootstatus "${udid}" -b >/dev/null
      xcrun simctl status_bar "${udid}" override --time "9:41" --batteryState charged \
        --batteryLevel 100 --cellularBars 4 --wifiBars 3 >/dev/null 2>&1 || true
      out="screenshots/${family}/${model}/${language}"
      # A full run starts clean; --scenes retakes only those and keeps the others.
      [[ -n "${SCENES}" ]] || rm -rf "${out}"
      mkdir -p "${out}"
      echo "-- ${language}"
      # xcodebuild passes TEST_RUNNER_<NAME> on to the tests as <NAME>.
      TEST_RUNNER_SCREENSHOT_DIR="${REPO_ROOT}/${out}" \
      TEST_RUNNER_SCREENSHOT_LANG="${language}" \
      TEST_RUNNER_SCREENSHOT_SCENES="${SCENES}" \
        xcodebuild test-without-building \
          -xctestrun "${xctestrun}" \
          -destination "id=${udid}" \
          -resultBundlePath "build/Screenshots-${family}-${language}-$(date +%s).xcresult" \
          2>&1 | pretty
      echo "   $(find "${out}" -name '*.png' | wc -l | tr -d ' ') screenshots in ${out}"
      xcrun simctl status_bar "${udid}" clear >/dev/null 2>&1 || true
      xcrun simctl shutdown "${udid}" >/dev/null 2>&1 || true
    done
  done
fi

python3 scripts/raw_to_asc.py --devices "${DEVICES}" --languages "${LANGUAGES}"
