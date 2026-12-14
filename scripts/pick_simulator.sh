#!/usr/bin/env bash
# Prints "<udid> <model-slug>" of the simulator to use for a device family (macOS + Xcode).
#
#   scripts/pick_simulator.sh iphone|ipad [iphone=iphone-17-pro-max,ipad=...]
#
# Picks the biggest screens, which App Store Connect wants for screenshots: the newest iPhone
# Pro Max (6.9") and the iPad Pro 13-inch, on the newest installed iOS runtime. Uses (or
# creates) a simulator named "<APP_TARGET> <model>", so runs never touch your own simulators.
set -euo pipefail
source "$(dirname "$0")/env.sh"
require_macos

FAMILY="${1:?iphone or ipad}"
WANTED=""
MODELS="${2:-}"
for entry in ${MODELS//,/ }; do
  [[ "${entry}" == "${FAMILY}="* ]] && WANTED="${entry#*=}"
done

slug() { echo "$1" | tr '[:upper:]' '[:lower:]' | sed -E 's/[^a-z0-9]+/-/g; s/^-|-$//g'; }

# "Name|identifier" for every device type, e.g. "iPhone 17 Pro Max|com.apple...iPhone-17-Pro-Max".
types="$(xcrun simctl list devicetypes | sed -nE 's/^(.+) \((com\.apple\.CoreSimulator\.SimDeviceType\.[^)]+)\)$/\1|\2/p')"

pick_type() {
  local names
  names="$(echo "${types}" | cut -d'|' -f1)"
  if [[ -n "${WANTED}" ]]; then
    while IFS= read -r name; do
      [[ "$(slug "${name}")" == "${WANTED}" ]] && { echo "${name}"; return; }
    done <<< "${names}"
    return
  fi
  case "${FAMILY}" in
    iphone)
      echo "${names}" | grep -E '^iPhone [0-9]+ Pro Max$' | sort -V | tail -n 1 | grep . \
        || echo "${names}" | grep -E '^iPhone [0-9]+ Pro$' | sort -V | tail -n 1 ;;
    ipad)
      echo "${names}" | grep -E '^iPad Pro 13-inch' | sort -V | tail -n 1 | grep . \
        || echo "${names}" | grep -E '^iPad Pro' | sort -V | tail -n 1 ;;
    *) echo "Unknown family ${FAMILY} (iphone or ipad)." >&2; exit 2 ;;
  esac
}

type_name="$(pick_type || true)"
[[ -n "${type_name}" ]] || { echo "No simulator type for ${FAMILY} ${WANTED}." >&2; exit 1; }
type_id="$(echo "${types}" | grep -F "${type_name}|" | head -n 1 | cut -d'|' -f2)"

# Newest available iOS runtime, e.g. "com.apple.CoreSimulator.SimRuntime.iOS-26-2".
runtime="$(xcrun simctl list runtimes | grep -E '^iOS [0-9.]+ ' | grep -v unavailable \
  | sed -E 's/^iOS ([0-9.]+) .* - (com\.apple\.CoreSimulator\.SimRuntime\.[^ ]+)$/\1 \2/' \
  | sort -V | tail -n 1 | cut -d' ' -f2)"
[[ -n "${runtime}" ]] || { echo "No iOS simulator runtime installed (Xcode > Settings > Components)." >&2; exit 1; }

name="${APP_TARGET} ${type_name}"
udid="$(xcrun simctl list devices available | grep -F "    ${name} (" | head -n 1 \
  | sed -E 's/.*\(([0-9A-F-]{36})\).*/\1/' || true)"
if [[ -z "${udid}" ]]; then
  udid="$(xcrun simctl create "${name}" "${type_id}" "${runtime}")"
  echo "Created simulator ${name} (${runtime##*.})." >&2
fi
echo "${udid} $(slug "${type_name}")"
