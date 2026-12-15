#!/usr/bin/env bash
# App Store Connect from any OS, through asc (scripts/asc.sh). The GitHub workflows run these;
# you can too, with the credentials in scripts/asc.sh.
#
#   scripts/appstore.sh app-id                 # the app's numeric App Store Connect ID
#   scripts/appstore.sh metadata               # upload appstore/metadata for APP_VERSION
#   scripts/appstore.sh screenshots [dir]      # upload dist/screenshots (replaces the version's)
#   scripts/appstore.sh submit [--build-number N] [--automatic-release]
#                                              # send a processed build of APP_VERSION to App Review
#
# Each command creates the App Store version APP_VERSION first if it doesn't exist yet.
# Needs jq.
set -euo pipefail
source "$(dirname "$0")/env.sh"

asc() { "${REPO_ROOT}/scripts/asc.sh" "$@"; }
command -v jq >/dev/null 2>&1 || { echo "jq is missing (brew install jq / apt install jq)." >&2; exit 3; }

app_id() {
  local id
  id="$(asc apps list --bundle-id "${APP_BUNDLE_ID}" --output json | jq -r '.data[0].id // empty')"
  if [[ -z "${id}" ]]; then
    echo "No App Store Connect app has the bundle ID ${APP_BUNDLE_ID}." >&2
    echo "Create it at https://appstoreconnect.apple.com/apps (+ > New App), see Docs/SETUP.md." >&2
    return 1
  fi
  echo "${id}"
}

# The App Store version APP_VERSION, created when missing; prints its ID.
version_id() {
  asc versions create --app "$1" --version "${APP_VERSION}" --platform IOS --if-exists skip \
    --output json | jq -r '.id'
}

metadata() {
  "${REPO_ROOT}/scripts/validate_metadata.sh" --for-upload
  local app version
  app="$(app_id)"
  version="$(version_id "${app}")"
  echo "Uploading appstore/metadata to ${APP_VERSION} (version ${version})..."
  asc migrate import --app "${app}" --version-id "${version}" --fastlane-dir appstore \
    --skip-screenshots --skip-previews --skip-app-clip --confirm --output table
  local category
  category="$(sed -n '1p' appstore/metadata/primary_category.txt 2>/dev/null | tr -d '[:space:]')"
  if [[ -n "${category}" ]]; then
    asc categories set --app "${app}" --primary "${category}" --output table
  fi
}

# dist/screenshots/<iphone|ipad>/<locale>/*.png, the layout scripts/screenshots.sh writes.
screenshots() {
  local root="${1:-dist/screenshots}" app family type
  [[ -d "${root}" ]] || { echo "No screenshots in ${root} (scripts/screenshots.sh makes them)." >&2; exit 1; }
  app="$(app_id)"
  version_id "${app}" >/dev/null
  for family in iphone ipad; do
    [[ -d "${root}/${family}" ]] || continue
    case "${family}" in
      iphone) type=IPHONE_69 ;;
      ipad) type=IPAD_PRO_3GEN_129 ;;
    esac
    echo "Uploading ${family} screenshots (${type})..."
    asc screenshots upload --app "${app}" --version "${APP_VERSION}" --path "${root}/${family}" \
      --device-type "${type}" --replace --confirm --output table
  done
}

submit() {
  local build="" release=MANUAL
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --build-number) build="$2"; shift 2 ;;
      --automatic-release) release=AFTER_APPROVAL; shift ;;
      *) echo "Unknown option: $1" >&2; exit 2 ;;
    esac
  done
  local app version
  app="$(app_id)"
  version="$(version_id "${app}")"
  asc versions update --version-id "${version}" --release-type "${release}" --output table
  local pick=(--latest)
  [[ -n "${build}" ]] && pick=(--build-number "${build}")
  asc review submit --app "${app}" --version-id "${version}" "${pick[@]}" --wait --confirm \
    --output table
  echo "Submitted ${APP_VERSION} for review (release: ${release})."
}

command="${1:-}"
shift || true
case "${command}" in
  app-id) app_id ;;
  metadata) metadata ;;
  screenshots) screenshots "$@" ;;
  submit) submit "$@" ;;
  *) sed -n '2,12p' "$0"; exit 2 ;;
esac
