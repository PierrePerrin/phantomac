#!/usr/bin/env bash
# Checks fastlane/metadata against App Store Connect's length limits.
#   scripts/validate_metadata.sh               # limits; TODO placeholders are warnings
#   scripts/validate_metadata.sh --for-upload  # TODO placeholders fail too (upload workflows)
set -euo pipefail
cd "$(dirname "$0")/../fastlane/metadata"

FOR_UPLOAD=0
[[ "${1:-}" == "--for-upload" ]] && FOR_UPLOAD=1

# Folders that aren't languages.
is_locale() {
  case "$1" in
    review_information|trade_representative_contact_information|app_clip_review_information) return 1 ;;
  esac
  return 0
}

limit_for() {
  case "$1" in
    name.txt|subtitle.txt) echo 30 ;;
    keywords.txt) echo 100 ;;
    promotional_text.txt) echo 170 ;;
    description.txt|release_notes.txt) echo 4000 ;;
    *) echo "" ;;
  esac
}

# Length of a file's text without surrounding blank lines: characters (UTF-8 continuation
# bytes are not counted), or bytes for keywords, which App Store Connect counts in bytes.
text_length() {
  local text
  text="$(sed -e '/./,$!d' "$1")"
  if [[ "$2" == bytes ]]; then
    printf '%s' "${text}" | LC_ALL=C wc -c | tr -d ' '
  else
    printf '%s' "${text}" | LC_ALL=C tr -d '\200-\277' | LC_ALL=C wc -c | tr -d ' '
  fi
}

errors=0
locales=0
for dir in */; do
  locale="${dir%/}"
  is_locale "${locale}" || continue
  locales=$((locales + 1))
  echo "=== ${locale}"
  for required in name.txt subtitle.txt keywords.txt description.txt privacy_url.txt support_url.txt; do
    if [[ ! -f "${locale}/${required}" ]]; then
      echo "  ✗ missing ${required}"
      errors=$((errors + 1))
    fi
  done
  for file in "${locale}"/*.txt; do
    name="$(basename "${file}")"
    limit="$(limit_for "${name}")"
    [[ -n "${limit}" ]] || continue
    unit=characters
    [[ "${name}" == keywords.txt ]] && unit=bytes
    length="$(text_length "${file}" "${unit}")"
    if (( length > limit )); then
      echo "  ✗ ${name}: ${length}/${limit}"
      errors=$((errors + 1))
    else
      echo "  ✓ ${name}: ${length}/${limit}"
    fi
  done
done

placeholders="$(grep -rlE '^[[:space:]]*TODO' --include='*.txt' . | sed 's|^\./||' | sort | tr '\n' ' ' || true)"
if [[ -n "${placeholders}" ]]; then
  echo
  if (( FOR_UPLOAD )); then
    echo "✗ Still TODO: ${placeholders}"
    errors=$((errors + 1))
  else
    echo "! Still TODO: ${placeholders}"
  fi
fi

echo
if (( errors )); then
  echo "❌ Metadata check failed (${errors} problem(s))."
  exit 1
fi
echo "✅ Metadata OK in ${locales} locale(s)."
