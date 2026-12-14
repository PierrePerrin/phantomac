---
name: rename-app
description: Rename the app - Xcode target and folders, Home Screen name, bundle ID or team ID - consistently across project.yml, Swift code, scripts, docs and app.env.
---

# Rename the app

```sh
python3 scripts/rename_app.py NoteBox                       # target, folders, types, docs
python3 scripts/rename_app.py NoteBox --display-name "Note Box" --bundle-id com.me.notebox --team-id ABCDE12345
```

- **Target name** (`APP_TARGET`, PascalCase): the script replaces the current name in every
  tracked text file and renames files and folders (`HelloWorld/` -> `NoteBox/`,
  `HelloWorldApp.swift` -> `NoteBoxApp.swift`, `HelloWorldTests`...). Run it on a clean
  working tree so the diff is easy to review.
- **Home Screen name**: only `APP_DISPLAY_NAME` in `app.env` (30 characters max).
- **App Store name**: `fastlane/metadata/<locale>/name.txt`, separate from the display name.
- **Bundle ID**: `APP_BUNDLE_ID`. Changing it after the app exists on App Store Connect makes
  a different app: register the new ID (`bundle exec fastlane apple_setup`) and create a new
  App Store Connect app. Test bundle IDs follow automatically (`<id>.tests`, `<id>.uitests`).

Then:

```sh
scripts/lint.sh
git grep -n "<old name>"     # leftovers, e.g. in prose the script skipped
```

On macOS, `scripts/build.sh` confirms it compiles; otherwise say it is uncompiled until
the Build & test workflow runs.
