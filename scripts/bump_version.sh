#!/usr/bin/env bash
# Changes APP_VERSION in app.env (the version on the App Store).
#   scripts/bump_version.sh patch|minor|major
#   scripts/bump_version.sh 2.0.0
set -euo pipefail
source "$(dirname "$0")/env.sh"

current="${APP_VERSION}"
IFS=. read -r major minor patch <<< "${current}"
case "${1:-}" in
  patch) next="${major}.${minor}.$((patch + 1))" ;;
  minor) next="${major}.$((minor + 1)).0" ;;
  major) next="$((major + 1)).0.0" ;;
  [0-9]*.[0-9]*.[0-9]*) next="$1" ;;
  *) sed -n '2,4p' "$0"; exit 2 ;;
esac

sed -i.bak -E "s/^APP_VERSION=.*/APP_VERSION=${next}/" app.env && rm -f app.env.bak
echo "APP_VERSION ${current} -> ${next}"
echo "Write the What's New in fastlane/metadata/<locale>/release_notes.txt, then tag v${next} to ship it."
