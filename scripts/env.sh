#!/usr/bin/env bash
# Sourced by the other scripts: loads app.env into the environment and moves to the repo root.
#   source "$(dirname "$0")/env.sh"
# Values already set in the environment win, so CI or a one-off run can override any of them:
#   APP_VERSION=1.2.0 scripts/generate.sh

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${REPO_ROOT}"

if [[ ! -f app.env ]]; then
  echo "app.env is missing at ${REPO_ROOT}." >&2
  exit 1
fi

while IFS= read -r line || [[ -n "${line}" ]]; do
  [[ "${line}" =~ ^([A-Z][A-Z0-9_]*)=(.*)$ ]] || continue
  key="${BASH_REMATCH[1]}"
  value="${BASH_REMATCH[2]}"
  value="${value%\"}"; value="${value#\"}"
  [[ -n "${!key:-}" ]] || export "${key}=${value}"
done < app.env
export REPO_ROOT

is_macos() { [[ "$(uname -s)" == "Darwin" ]]; }

require_macos() {
  if ! is_macos; then
    echo "$(basename "$0") needs Xcode, so it runs on macOS only." >&2
    echo "Without a Mac, run it on GitHub Actions instead (see Docs/CI.md)." >&2
    exit 3
  fi
}

# xcbeautify when installed (brew install xcbeautify), plain output otherwise.
pretty() {
  if command -v xcbeautify >/dev/null 2>&1; then xcbeautify; else cat; fi
}
