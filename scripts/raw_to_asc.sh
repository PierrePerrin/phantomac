#!/usr/bin/env bash
# Lays the raw simulator screenshots out for App Store Connect (no frames or captions).
#
#   scripts/raw_to_asc.sh [--devices ipad,iphone] [--languages en,fr]
#
# Reads screenshots/<family>/<model>/<language>/NN-Scene.png (scripts/screenshots.sh) and
# writes dist/asc-upload/<App Store locale>/<family>-NN-Scene.png, the fastlane deliver layout,
# for each language (default: every language with a fastlane/metadata folder). A scene a
# language has no capture of reuses the English one. 6.9" iPhone and 13" iPad shots are
# already App Store sizes. For designed cards, add a step after this one that rewrites
# dist/asc-upload/.
set -euo pipefail
cd "$(dirname "$0")/.."

DEVICES="ipad,iphone"
LANGUAGES=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --devices) DEVICES="$2"; shift 2 ;;
    --languages) LANGUAGES="$2"; shift 2 ;;
    *) echo "Unknown option: $1" >&2; exit 2 ;;
  esac
done

# Simulator language -> App Store Connect locale, and back.
asc_locale() {
  case "$1" in
    en) echo en-US ;; fr) echo fr-FR ;; es) echo es-ES ;; de) echo de-DE ;; it) echo it ;;
    pt-BR) echo pt-BR ;; ja) echo ja ;; ko) echo ko ;; zh-Hans) echo zh-Hans ;; zh-Hant) echo zh-Hant ;;
    *) return 1 ;;
  esac
}
language_of() {
  case "$1" in
    en-US) echo en ;; fr-FR) echo fr ;; es-ES) echo es ;; de-DE) echo de ;; it) echo it ;;
    pt-BR) echo pt-BR ;; ja) echo ja ;; ko) echo ko ;; zh-Hans) echo zh-Hans ;; zh-Hant) echo zh-Hant ;;
    *) return 1 ;;
  esac
}

if [[ -z "${LANGUAGES}" ]]; then
  for dir in fastlane/metadata/*/; do
    language="$(language_of "$(basename "${dir}")" || true)"
    [[ -n "${language}" ]] && LANGUAGES="${LANGUAGES:+${LANGUAGES},}${language}"
  done
  LANGUAGES="${LANGUAGES:-en}"
fi
for language in ${LANGUAGES//,/ }; do
  asc_locale "${language}" >/dev/null || { echo "Unknown language ${language} (en, fr, es, de, it, pt-BR, ja, ko, zh-Hans, zh-Hant)." >&2; exit 2; }
done

rm -rf dist/asc-upload
copied=0
for family in ${DEVICES//,/ }; do
  # One model per family: the most recently captured.
  model="$(ls -td "screenshots/${family}"/*/ 2>/dev/null | head -n 1 || true)"
  if [[ -z "${model}" ]]; then
    echo "No raw ${family} screenshots in screenshots/${family}." >&2
    exit 1
  fi
  for language in ${LANGUAGES//,/ }; do
    out="dist/asc-upload/$(asc_locale "${language}")"
    mkdir -p "${out}"
    for shot in "${model}en"/*.png "${model}${language}"/*.png; do
      [[ -f "${shot}" ]] || continue
      name="$(basename "${shot}")"
      # The language's own capture wins over the English one (copied later, same name).
      cp "${shot}" "${out}/${family}-${name}"
    done
    count="$(find "${out}" -name "${family}-*.png" | wc -l | tr -d ' ')"
    copied=$((copied + count))
  done
done
if (( copied == 0 )); then
  echo "No raw screenshots to lay out." >&2
  exit 1
fi
echo "Laid out ${copied} screenshots in dist/asc-upload for ${LANGUAGES}."
