#!/usr/bin/env bash
# Every check that needs no Mac: SwiftLint (strict), app.env, agent skill copies, committed
# secrets and App Store metadata limits. Runs on Linux, macOS, Windows (WSL), Codespaces.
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

# SwiftLint: the installed one, else a Linux build downloaded into .tools/.
swiftlint_bin() {
  if command -v swiftlint >/dev/null 2>&1; then
    command -v swiftlint
    return
  fi
  if is_macos; then
    echo "SwiftLint is not installed: brew install swiftlint" >&2
    return 1
  fi
  local dir="${REPO_ROOT}/.tools/swiftlint-${SWIFTLINT_VERSION:-latest}"
  # swiftlint-static needs no Swift toolchain; the few rules that need SourceKit are skipped
  # on Linux (they still run on macOS).
  if [[ ! -x "${dir}/swiftlint-static" ]]; then
    local url="https://github.com/realm/SwiftLint/releases/latest/download/swiftlint_linux_amd64.zip"
    if [[ -n "${SWIFTLINT_VERSION:-}" ]]; then
      url="https://github.com/realm/SwiftLint/releases/download/${SWIFTLINT_VERSION}/swiftlint_linux_amd64.zip"
    fi
    [[ "$(uname -m)" == "aarch64" || "$(uname -m)" == "arm64" ]] && url="${url/amd64/arm64}"
    echo "Downloading SwiftLint ${SWIFTLINT_VERSION:-latest} for Linux..." >&2
    mkdir -p "${dir}"
    curl -fsSL "${url}" -o "${dir}/swiftlint.zip"
    (cd "${dir}" && unzip -oq swiftlint.zip && rm swiftlint.zip && chmod +x swiftlint*)
  fi
  echo "${dir}/swiftlint-static"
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
python3 scripts/check_config.py || failures=$((failures + 1))

step "Agent skills"
python3 scripts/sync_skills.py --check || failures=$((failures + 1))

step "Secrets"
scripts/check_no_secrets.sh || failures=$((failures + 1))

step "App Store metadata"
metadata_args=()
(( RELEASE )) && metadata_args+=(--for-upload)
python3 scripts/validate_metadata.py ${metadata_args[@]+"${metadata_args[@]}"} || failures=$((failures + 1))

echo
if (( failures )); then
  echo "❌ ${failures} check(s) failed."
  exit 1
fi
echo "✅ All checks passed."
