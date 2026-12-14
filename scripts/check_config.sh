#!/usr/bin/env bash
# Checks app.env: every key is there and well formed.
#   scripts/check_config.sh            # lint: an empty APP_TEAM_ID is only a warning
#   scripts/check_config.sh --release  # signing and uploads: the team ID is required and
#                                      # the example bundle ID is refused
set -euo pipefail
cd "$(dirname "$0")/.."

RELEASE=0
[[ "${1:-}" == "--release" ]] && RELEASE=1

# Reads KEY from app.env (quotes removed), empty when missing.
value() {
  sed -n "s/^$1=//p" app.env | head -n 1 | sed -e 's/^"//' -e 's/"$//'
}
has() { grep -q "^$1=" app.env; }

errors=0
warnings=0
error() { echo "✗ $*"; errors=$((errors + 1)); }
warn() { echo "! $*"; warnings=$((warnings + 1)); }
strict() { if (( RELEASE )); then error "$@"; else warn "$@"; fi; }

check() {
  local key="$1" pattern="$2" hint="$3"
  if ! has "${key}"; then
    error "${key} is missing"
  elif ! [[ "$(value "${key}")" =~ ${pattern} ]]; then
    error "${key}=\"$(value "${key}")\" should be ${hint}"
  fi
}

check APP_TARGET '^[A-Za-z][A-Za-z0-9]*$' "letters and digits, starting with a letter"
check APP_DISPLAY_NAME '^.{1,30}$' "1 to 30 characters"
check APP_BUNDLE_ID '^[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)+$' "reverse-DNS, like com.yourname.app"
check APP_VERSION '^[0-9]+\.[0-9]+\.[0-9]+$' "semver, like 1.0.0"
check IOS_DEPLOYMENT_TARGET '^[0-9]+\.[0-9]+$' "like 26.0"
check SIGNING_MODE '^(api|match)$' "api or match"

team="$(value APP_TEAM_ID)"
if [[ -z "${team}" ]]; then
  strict "APP_TEAM_ID is empty (needed to sign and upload)"
elif ! [[ "${team}" =~ ^[A-Z0-9]{10}$ ]]; then
  error "APP_TEAM_ID=\"${team}\" should be 10 uppercase letters and digits"
fi

[[ "$(value APP_BUNDLE_ID)" == com.example.* ]] && strict "APP_BUNDLE_ID is still the example (com.example.*)"

target="$(value APP_TARGET)"
if [[ -n "${target}" && ! -d "${target}" ]]; then
  error "APP_TARGET=${target} but there is no ${target}/ folder (use scripts/rename_app.sh)"
fi

if (( errors )); then
  exit 1
fi
echo "✅ app.env OK: $(value APP_DISPLAY_NAME) $(value APP_VERSION) ($(value APP_BUNDLE_ID))"
