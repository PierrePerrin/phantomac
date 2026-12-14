#!/usr/bin/env bash
# Archives, signs and uploads a build to TestFlight (macOS + Xcode; without a Mac, run the
# "TestFlight" workflow or push a v* tag).
#   scripts/testflight.sh                    # build number = highest in App Store Connect + 1
#   scripts/testflight.sh --build-number 42
#
# Signing: the Apple Distribution certificate from DIST_CERT_P12_BASE64 + DIST_CERT_PASSWORD
# (GitHub secrets), or signing/distribution.p12 + signing/distribution.p12.password on your
# machine (scripts/apple_setup.sh makes them). It goes into a throwaway keychain; asc fetches
# the App Store profile (or creates it) and sets manual signing on the app target only.
# App Store Connect credentials: see scripts/asc.sh. Needs jq.
set -euo pipefail
source "$(dirname "$0")/env.sh"
require_macos

BUILD_NUMBER=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --build-number) BUILD_NUMBER="$2"; shift 2 ;;
    -h|--help) sed -n '2,11p' "$0"; exit 0 ;;
    *) echo "Unknown option: $1" >&2; exit 2 ;;
  esac
done

asc() { "${REPO_ROOT}/scripts/asc.sh" "$@"; }
command -v jq >/dev/null 2>&1 || { echo "jq is missing (brew install jq)." >&2; exit 3; }
[[ -n "${APP_TEAM_ID:-}" ]] || { echo "Set APP_TEAM_ID in app.env before signing." >&2; exit 1; }

work="${REPO_ROOT}/build/signing"
release="${REPO_ROOT}/build/release"
rm -rf "${work}" "${release}"
mkdir -p "${work}" "${release}"
chmod 700 "${work}"

# 1. The distribution identity, in a keychain made for this run and deleted at the end.
p12="${work}/distribution.p12"
p12_password="${work}/p12.password"
if [[ -n "${DIST_CERT_P12_BASE64:-}" ]]; then
  : "${DIST_CERT_PASSWORD:?DIST_CERT_PASSWORD is missing (Docs/SETUP.md)}"
  printf '%s' "${DIST_CERT_P12_BASE64}" | base64 --decode > "${p12}"
  printf '%s' "${DIST_CERT_PASSWORD}" > "${p12_password}"
elif [[ -f signing/distribution.p12 && -f signing/distribution.p12.password ]]; then
  cp signing/distribution.p12 "${p12}"
  cp signing/distribution.p12.password "${p12_password}"
else
  echo "No distribution certificate: set DIST_CERT_P12_BASE64 and DIST_CERT_PASSWORD, or run" >&2
  echo "scripts/apple_setup.sh to create signing/distribution.p12 (Docs/SETUP.md)." >&2
  exit 1
fi
chmod 600 "${p12}" "${p12_password}"
keychain="${work}/release.keychain-db"
keychain_password="${work}/keychain.password"
openssl rand -base64 24 > "${keychain_password}"
chmod 600 "${keychain_password}"
cleanup() {
  asc signing keychain delete --keychain "${keychain}" --confirm --output table >/dev/null 2>&1 || true
  rm -f "${p12}" "${p12_password}" "${keychain_password}"
}
trap cleanup EXIT
asc signing keychain install --identity "${p12}" --identity-password-file "${p12_password}" \
  --keychain "${keychain}" --keychain-password-file "${keychain_password}" \
  --add-to-search-list --add-apple-intermediates --confirm --output table

# 2. The App Store profile for the bundle ID, created when there is none.
asc signing fetch --bundle-id "${APP_BUNDLE_ID}" --profile-type IOS_APP_STORE --create-missing \
  --output "${work}" --format json > "${work}/fetch.json"
profile="$(jq -r '.profileFile' "${work}/fetch.json")"
asc profiles local install --path "${profile}" --force --output table

# 3. Manual signing on the app target, from the profile, and the matching ExportOptions.plist.
scripts/generate.sh
asc xcode signing plan --project "${APP_TARGET}.xcodeproj" --profile "${profile}" \
  --configuration Release --export-method app-store --state-dir "${work}/xcode" \
  --export-options-out "${work}/ExportOptions.plist" --overwrite --output json > "${work}/plan.json"
if [[ "$(jq -r '.ready' "${work}/plan.json")" != "true" ]]; then
  jq . "${work}/plan.json" >&2
  echo "The profile doesn't fit the app target (see above). If it lacks this certificate," >&2
  echo "delete it at https://developer.apple.com/account/resources/profiles/list and run again." >&2
  exit 1
fi
asc xcode signing apply --plan "$(jq -r '.planPath' "${work}/plan.json")" --confirm --output table

# 4. Build number: highest in App Store Connect (any version) + 1, unless given.
app="$(scripts/appstore.sh app-id)"
if [[ -z "${BUILD_NUMBER}" ]]; then
  BUILD_NUMBER="$(asc builds next-build-number --app "${app}" --output json | jq -r '.nextBuildNumber')"
fi
echo "Version ${APP_VERSION} (${BUILD_NUMBER})"

# 5. Archive, export, upload.
asc xcode archive --project "${APP_TARGET}.xcodeproj" --scheme "${APP_TARGET}" \
  --configuration Release --destination "generic/platform=iOS" \
  --archive-path "${release}/${APP_TARGET}.xcarchive" \
  --xcodebuild-flag=-skipMacroValidation \
  --xcodebuild-flag="CURRENT_PROJECT_VERSION=${BUILD_NUMBER}" --output table
asc xcode export --archive-path "${release}/${APP_TARGET}.xcarchive" \
  --export-options "${work}/ExportOptions.plist" --export-dir "${release}/export" \
  --ipa-path "${release}/${APP_TARGET}.ipa" --output table
asc builds upload --app "${app}" --ipa "${release}/${APP_TARGET}.ipa" --output table
echo "✅ Uploaded ${APP_VERSION} (${BUILD_NUMBER}). It shows in TestFlight once Apple has processed it."
