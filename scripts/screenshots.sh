#!/usr/bin/env bash
# App Store screenshots, captured on simulators (macOS + Xcode; without a Mac, run the
# "Screenshots" workflow).
#
#   scripts/screenshots.sh                                   # iPhone + iPad, English
#   scripts/screenshots.sh --devices iphone --languages en,fr
#
# Builds the <APP_TARGET>Screenshots scheme once, then runs ScreenshotTests on one simulator
# per device family and language. The shots land in dist/asc-upload/<App Store locale>/
# as <family>-NN-Scene.png, the layout `fastlane upload_screenshots` sends as is. 6.9" iPhone
# and 13" iPad shots are already App Store sizes.
set -euo pipefail
source "$(dirname "$0")/env.sh"
require_macos

DEVICES="ipad,iphone"
LANGUAGES="en"
while [[ $# -gt 0 ]]; do
  case "$1" in
    --devices) DEVICES="$2"; shift 2 ;;
    --languages) LANGUAGES="$2"; shift 2 ;;
    -h|--help) sed -n '2,11p' "$0"; exit 0 ;;
    *) echo "Unknown option: $1" >&2; exit 2 ;;
  esac
done

# Simulator language -> "<App Store Connect locale> <simulator locale>".
locales() {
  case "$1" in
    en) echo "en-US en_US" ;; fr) echo "fr-FR fr_FR" ;; es) echo "es-ES es_ES" ;;
    de) echo "de-DE de_DE" ;; it) echo "it it_IT" ;; pt-BR) echo "pt-BR pt_BR" ;;
    ja) echo "ja ja_JP" ;; ko) echo "ko ko_KR" ;; zh-Hans) echo "zh-Hans zh_CN" ;;
    zh-Hant) echo "zh-Hant zh_TW" ;;
    *) echo "Unknown language $1 (en, fr, es, de, it, pt-BR, ja, ko, zh-Hans, zh-Hant)." >&2; return 1 ;;
  esac
}
for language in ${LANGUAGES//,/ }; do locales "${language}" >/dev/null; done

scripts/generate.sh
derived_data="build/ScreenshotDerivedData"
rm -f "${derived_data}/Build/Products"/*.xctestrun
rm -rf dist/asc-upload
mkdir -p build
echo "Building the ${APP_TARGET}Screenshots scheme..."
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
  found="$(scripts/pick_simulator.sh "${family}")"
  udid="${found%% *}"
  echo "== ${family}: ${found#* } (${udid})"
  for language in ${LANGUAGES//,/ }; do
    read -r asc_locale sim_locale <<< "$(locales "${language}")"
    # Set the language before boot, so the status bar matches.
    xcrun simctl shutdown "${udid}" >/dev/null 2>&1 || true
    prefs="${HOME}/Library/Developer/CoreSimulator/Devices/${udid}/data/Library/Preferences/.GlobalPreferences.plist"
    if [[ -f "${prefs}" ]]; then
      plutil -replace AppleLanguages -json "[\"${language}\"]" "${prefs}" || true
      plutil -replace AppleLocale -string "${sim_locale}" "${prefs}" || true
    fi
    xcrun simctl boot "${udid}" 2>/dev/null || true
    xcrun simctl bootstatus "${udid}" -b >/dev/null
    xcrun simctl status_bar "${udid}" override --time "9:41" --batteryState charged \
      --batteryLevel 100 --cellularBars 4 --wifiBars 3 >/dev/null 2>&1 || true
    out="dist/asc-upload/${asc_locale}"
    mkdir -p "${out}"
    echo "-- ${language}"
    # xcodebuild passes TEST_RUNNER_<NAME> on to the tests as <NAME>.
    TEST_RUNNER_SCREENSHOT_DIR="${REPO_ROOT}/${out}" \
    TEST_RUNNER_SCREENSHOT_PREFIX="${family}-" \
    TEST_RUNNER_SCREENSHOT_LANG="${language}" \
      xcodebuild test-without-building \
        -xctestrun "${xctestrun}" \
        -destination "id=${udid}" \
        -resultBundlePath "build/Screenshots-${family}-${language}-$(date +%s).xcresult" \
        2>&1 | pretty
    echo "   $(find "${out}" -name "${family}-*.png" | wc -l | tr -d ' ') screenshots in ${out}"
    xcrun simctl status_bar "${udid}" clear >/dev/null 2>&1 || true
    xcrun simctl shutdown "${udid}" >/dev/null 2>&1 || true
  done
done
