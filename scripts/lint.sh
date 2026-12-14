#!/usr/bin/env bash
# Every check that needs no Mac: SwiftLint (strict), app.env, committed secrets and
# App Store metadata limits. Runs on Linux, macOS, Windows (WSL), Codespaces.
#   scripts/lint.sh            # all checks
#   scripts/lint.sh --fix      # let SwiftLint correct what it can first
#   scripts/lint.sh --release  # also fail on TODO placeholders in fastlane/metadata
set -euo pipefail
source "$(dirname "$0")/env.sh"

FIX=0
RELEASE=0
for arg in "$@"; do
  case "${arg}" in
    --fix) FIX=1 ;;
    --release) RELEASE=1 ;;
    -h|--help) sed -n '2,7p' "$0"; exit 0 ;;
    *) echo "Unknown option: ${arg}" >&2; exit 2 ;;
  esac
done

failures=0
step() { echo; echo "== $*"; }

# SwiftLint: SWIFTLINT_VERSION from app.env, downloaded into .tools/ (macOS or Linux build),
# so every machine and CI lint alike. With SWIFTLINT_VERSION empty, the installed one wins.
swiftlint_bin() {
  if [[ -z "${SWIFTLINT_VERSION:-}" ]] && command -v swiftlint >/dev/null 2>&1; then
    command -v swiftlint
    return
  fi
  local dir="${REPO_ROOT}/.tools/swiftlint-${SWIFTLINT_VERSION:-latest}"
  # Linux: swiftlint-static needs no Swift toolchain; the few rules that need SourceKit are
  # skipped there (they still run on macOS).
  local asset="swiftlint_linux_amd64.zip" binary="swiftlint-static"
  if is_macos; then
    asset="portable_swiftlint.zip" binary="swiftlint"
  elif [[ "$(uname -m)" == "aarch64" || "$(uname -m)" == "arm64" ]]; then
    asset="swiftlint_linux_arm64.zip"
  fi
  if [[ ! -x "${dir}/${binary}" ]]; then
    local url="https://github.com/realm/SwiftLint/releases/latest/download/${asset}"
    if [[ -n "${SWIFTLINT_VERSION:-}" ]]; then
      url="https://github.com/realm/SwiftLint/releases/download/${SWIFTLINT_VERSION}/${asset}"
    fi
    echo "Downloading SwiftLint ${SWIFTLINT_VERSION:-latest}..." >&2
    mkdir -p "${dir}"
    curl -fsSL "${url}" -o "${dir}/swiftlint.zip"
    (cd "${dir}" && unzip -oq swiftlint.zip && rm swiftlint.zip && chmod +x swiftlint*)
  fi
  echo "${dir}/${binary}"
}

step "SwiftLint (strict)"
if SWIFTLINT="$(swiftlint_bin)"; then
  "${SWIFTLINT}" version
  (( FIX )) && "${SWIFTLINT}" lint --fix --quiet || true
  "${SWIFTLINT}" lint --strict --quiet || failures=$((failures + 1))
else
  failures=$((failures + 1))
fi

step "app.env"
scripts/check_config.sh || failures=$((failures + 1))

step "Secrets"
scripts/check_no_secrets.sh || failures=$((failures + 1))

step "App Store metadata"
metadata_args=()
(( RELEASE )) && metadata_args+=(--for-upload)
scripts/validate_metadata.sh ${metadata_args[@]+"${metadata_args[@]}"} || failures=$((failures + 1))

echo
if (( failures )); then
  echo "❌ ${failures} check(s) failed."
  exit 1
fi
echo "✅ All checks passed."
