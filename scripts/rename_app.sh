#!/usr/bin/env bash
# Renames the Xcode target (APP_TARGET in app.env) everywhere: folders, file names, project.yml, Swift
# types, scripts, docs and APP_TARGET in app.env. Optionally sets the other app.env values.
#
#   scripts/rename_app.sh NoteBox
#   scripts/rename_app.sh NoteBox --display-name "Note Box" --bundle-id com.me.notebox --team-id ABCDE12345
#
# Run it once on a clean working tree, then review the diff and commit.
set -euo pipefail
cd "$(dirname "$0")/.."

# Everything is in main, so bash has read the whole script before step 1 rewrites this file.
main() {

  local NEW="${1:-}" DISPLAY_NAME="" BUNDLE_ID="" TEAM_ID="" OLD files file tmp path dir base
  [[ "${NEW}" =~ ^[A-Z][A-Za-z0-9]*$ ]] || { sed -n '2,8p' "$0"; echo "Use letters and digits, starting with a capital letter (NoteBox)." >&2; exit 2; }
  shift

  while [[ $# -gt 0 ]]; do
    case "$1" in
      --display-name) DISPLAY_NAME="$2"; shift 2 ;;
      --bundle-id) BUNDLE_ID="$2"; shift 2 ;;
      --team-id) TEAM_ID="$2"; shift 2 ;;
      *) echo "Unknown option: $1" >&2; exit 2 ;;
    esac
  done

  # Replaces a whole KEY=... line of app.env (quoted when the value has spaces).
  set_env() {
    local key="$1" value="$2" tmp
    [[ "${value}" == *" "* ]] && value="\"${value}\""
    tmp="$(mktemp)"
    awk -v key="${key}" -v line="${key}=${value}" 'index($0, key "=") == 1 { print line; next } { print }' app.env > "${tmp}"
    cat "${tmp}" > app.env
    rm -f "${tmp}"
  }

  OLD="$(sed -n 's/^APP_TARGET=//p' app.env)"
  OLD="${OLD:-HelloWorld}"

  if [[ "${OLD}" != "${NEW}" ]]; then
    # 1. Text: every tracked text file that mentions the old name (binary files skipped).
    files="$(git ls-files -z | xargs -0 grep -Il -F -- "${OLD}" 2>/dev/null || true)"
    while IFS= read -r file; do
      [[ -n "${file}" ]] || continue
      [[ -L "${file}" ]] && continue
      tmp="$(mktemp)"
      sed "s/${OLD}/${NEW}/g" "${file}" > "${tmp}"
      cat "${tmp}" > "${file}"   # keeps the file's permissions
      rm -f "${tmp}"
    done <<< "${files}"
    # 2. Paths: deepest first, so a folder is renamed after the files in it.
    find . -depth -name "*${OLD}*" -not -path './.git/*' | while IFS= read -r path; do
      dir="$(dirname "${path}")"
      base="$(basename "${path}")"
      mv "${path}" "${dir}/${base//${OLD}/${NEW}}"
    done
    echo "Renamed ${OLD} to ${NEW}."
  fi

  [[ -n "${DISPLAY_NAME}" ]] && set_env APP_DISPLAY_NAME "${DISPLAY_NAME}"
  [[ -n "${BUNDLE_ID}" ]] && set_env APP_BUNDLE_ID "${BUNDLE_ID}"
  [[ -n "${TEAM_ID}" ]] && set_env APP_TEAM_ID "${TEAM_ID}"
  echo "Check with scripts/lint.sh, then commit."
}

main "$@"
exit
