#!/usr/bin/env bash
# Runs the App Store Connect CLI (asc, https://github.com/rorkai/App-Store-Connect-CLI) at the
# version pinned in app.env (ASC_VERSION). It downloads the binary into .tools/ on first use and
# checks it against the release checksums. Works on macOS and Linux (Windows: WSL or Git Bash).
#   scripts/asc.sh apps list
#   scripts/asc.sh --help
#
# Credentials, from the environment:
#   ASC_KEY_ID, ASC_ISSUER_ID and one of
#   ASC_PRIVATE_KEY_PATH  the AuthKey_XXXX.p8 you downloaded (on your machine)
#   ASC_PRIVATE_KEY_B64   the same file in base64 (the GitHub secret)
# or a profile you saved with `scripts/asc.sh auth login` (system keychain).
set -euo pipefail
source "$(dirname "$0")/env.sh"

asc_bin() {
  if [[ -z "${ASC_VERSION:-}" ]] && command -v asc >/dev/null 2>&1; then
    command -v asc
    return
  fi
  local version="${ASC_VERSION:?Set ASC_VERSION in app.env}"
  local os arch
  case "$(uname -s)" in
    Darwin) os=macOS ;;
    Linux) os=linux ;;
    *) echo "asc: unsupported system $(uname -s) (use WSL or Git Bash on Windows)." >&2; return 1 ;;
  esac
  case "$(uname -m)" in
    x86_64|amd64) arch=amd64 ;;
    arm64|aarch64) arch=arm64 ;;
    *) echo "asc: unsupported architecture $(uname -m)." >&2; return 1 ;;
  esac
  local dir="${REPO_ROOT}/.tools/asc-${version}"
  if [[ ! -x "${dir}/asc" ]]; then
    local asset="asc_${version}_${os}_${arch}"
    local base="https://github.com/rorkai/App-Store-Connect-CLI/releases/download/${version}"
    echo "Downloading asc ${version}..." >&2
    mkdir -p "${dir}"
    curl -fsSL --retry 3 "${base}/${asset}" -o "${dir}/${asset}"
    curl -fsSL --retry 3 "${base}/asc_${version}_checksums.txt" -o "${dir}/checksums.txt"
    local expected actual
    expected="$(awk -v name="${asset}" '$2 == name || $2 == "*" name { print $1 }' "${dir}/checksums.txt")"
    if command -v sha256sum >/dev/null 2>&1; then
      actual="$(sha256sum "${dir}/${asset}" | awk '{ print $1 }')"
    else
      actual="$(shasum -a 256 "${dir}/${asset}" | awk '{ print $1 }')"
    fi
    if [[ -z "${expected}" || "${expected}" != "${actual}" ]]; then
      rm -rf "${dir}"
      echo "asc: checksum mismatch for ${asset}, not installed." >&2
      return 1
    fi
    mv "${dir}/${asset}" "${dir}/asc"
    chmod +x "${dir}/asc"
    rm -f "${dir}/checksums.txt"
  fi
  echo "${dir}/asc"
}

# GitHub Actions: use only the environment's key, never a stored profile, and skip the
# update check.
if [[ -n "${CI:-}" ]]; then
  export ASC_BYPASS_KEYCHAIN=1 ASC_CONFIG_PATH="${RUNNER_TEMP:-/tmp}/asc-config.json"
fi
# asc sends anonymous usage telemetry by default; the template turns it off.
# Set ASC_TELEMETRY_DISABLED=0 to let it send.
export ASC_TELEMETRY_DISABLED="${ASC_TELEMETRY_DISABLED:-1}"

ASC="$(asc_bin)"
exec "${ASC}" "$@"
