---
name: release
description: Ship the app - bump the version, write What's New, upload a build to TestFlight, then submit it to App Review - from GitHub Actions, without a Mac.
---

# Release

Prerequisite: Apple setup done once (onboarding skill, or `Docs/SETUP.md`). Every step that starts a workflow
needs the user's go-ahead.

## 1. Version

```sh
scripts/bump_version.sh patch    # or minor, major, or 1.4.0
```
`APP_VERSION` in `app.env` is the only version. Build numbers are automatic: the TestFlight
lane uses the highest build in App Store Connect + 1.

Bump right after a version goes to review, so new TestFlight builds carry the next version.

## 2. What's New

Write `fastlane/metadata/<locale>/release_notes.txt` for every locale (max 4000 characters,
plain text). The English one is also the TestFlight "What to Test". Remove the `TODO`.
`scripts/lint.sh --release` must pass.

## 3. TestFlight

Commit, merge to `main`, then either:

```sh
git tag "v$(sed -n 's/^APP_VERSION=//p' app.env)" && git push origin --tags   # tag
gh workflow run testflight.yml --ref main                                      # or by hand
```

The tag must equal `v` + `APP_VERSION`, or the workflow stops. Apple processes the build for
5 to 30 minutes before testers see it.

## 4. App Review

Once the build is processed, and metadata and screenshots are uploaded (metadata and
screenshots skills):

```sh
gh workflow run app-store.yml --ref main -f automatic_release=false
```

`build_number` empty means the latest build of `APP_VERSION`. The first submission also needs
things only the App Store Connect website can do: App Privacy answers, age rating, pricing,
content rights. The workflow fails with Apple's message when one is missing; tell the user
which page to fill in.

## Failures

- Signing (certificate, profile, team): see "Signing failures" at the end of `Docs/SETUP.md`.
- "build number already used": run TestFlight with a higher `build_number` input.
- "version is closed for new builds": the version was already released; bump it.
