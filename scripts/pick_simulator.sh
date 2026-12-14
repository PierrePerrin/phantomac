#!/usr/bin/env bash
# Prints "<udid> <model-slug>" of the simulator to use for a device family (macOS + Xcode).
#
#   scripts/pick_simulator.sh iphone|ipad
#
# Picks the biggest screens, which App Store Connect wants for screenshots: the newest iPhone
# Pro Max (6.9") and the iPad Pro 13-inch, among the simulators of the newest installed iOS.
# Uses (or creates) a copy named "<APP_TARGET> <model>", so runs never touch your own simulators.
set -euo pipefail
source "$(dirname "$0")/env.sh"
require_macos

FAMILY="${1:?iphone or ipad}"
case "${FAMILY}" in
  iphone) patterns=('^iPhone [0-9]+ Pro Max$' '^iPhone [0-9]+ Pro$' '^iPhone') ;;
  ipad) patterns=('^iPad Pro 13-inch' '^iPad Pro' '^iPad') ;;
  *) echo "Unknown family ${FAMILY} (iphone or ipad)." >&2; exit 2 ;;
esac

slug() { echo "$1" | tr '[:upper:]' '[:lower:]' | sed -E 's/[^a-z0-9]+/-/g; s/^-|-$//g'; }

# "version|name|udid" for every available simulator, from sections like "-- iOS 26.2 --".
devices="$(xcrun simctl list devices available | awk '
  /^-- iOS [0-9.]+ --$/ { version = $3; next }
  /^-- / { version = ""; next }
  version != "" && match($0, /\([0-9A-F]+-[0-9A-F]+-[0-9A-F]+-[0-9A-F]+-[0-9A-F]+\)/) {
    name = substr($0, 1, RSTART - 2); sub(/^ +/, "", name)
    print version "|" name "|" substr($0, RSTART + 1, RLENGTH - 2)
  }')"
[[ -n "${devices}" ]] || { echo "No iOS simulator installed (Xcode > Settings > Components)." >&2; exit 1; }
newest="$(echo "${devices}" | cut -d'|' -f1 | sort -V | tail -n 1)"
names="$(echo "${devices}" | awk -F'|' -v v="${newest}" '$1 == v { print $2 }')"

model=""
for pattern in "${patterns[@]}"; do
  model="$(echo "${names}" | grep -E "${pattern}" | sort -V | tail -n 1 || true)"
  [[ -n "${model}" ]] && break
done
[[ -n "${model}" ]] || { echo "No ${FAMILY} simulator for iOS ${newest}." >&2; exit 1; }

name="${APP_TARGET} ${model}"
udid="$(echo "${devices}" | awk -F'|' -v v="${newest}" -v n="${name}" '$1 == v && $2 == n { print $3; exit }')"
if [[ -z "${udid}" ]]; then
  # The device type by name; simctl picks the newest runtime that supports it.
  if udid="$(xcrun simctl create "${name}" "${model}")"; then
    echo "Created simulator ${name}." >&2
  else
    udid="$(echo "${devices}" | awk -F'|' -v v="${newest}" -v n="${model}" '$1 == v && $2 == n { print $3; exit }')"
    echo "Could not create ${name}; using ${model} itself." >&2
  fi
fi
echo "${udid} $(slug "${model}")"
