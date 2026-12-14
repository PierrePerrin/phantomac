---
name: add-file-to-project
description: Add Swift files, resources, Swift packages, new targets (widgets, extensions) or capabilities to the XcodeGen project without Xcode or a Mac.
---

# Add files and project changes

The Xcode project is **generated** from `project.yml` by XcodeGen (`scripts/generate.sh`, run
by every macOS script and workflow). `*.xcodeproj` is git-ignored. Never create or edit
`project.pbxproj`; agents used to Xcode projects often try to, and it's always wrong here.

## Swift files and resources

Just create the file in the right folder. No other change.

| Put it in | It becomes part of |
|---|---|
| `HelloWorld/**` | the app (Swift, asset catalogs, `.xcstrings`, JSON, fonts...) |
| `HelloWorldTests/**` | unit tests |
| `HelloWorldUITests/**` | UI tests |

`HelloWorld/Info.plist` is excluded from the sources on purpose (it is merged as the Info.plist).

Images and colors go in `HelloWorld/Resources/Assets.xcassets/<Name>.imageset/` or
`.colorset/` with a `Contents.json` (copy the shape of `AccentColor.colorset`). Xcode
generates symbols: `Image(.name)`, `Color(.name)`.

## Info.plist keys

Add `INFOPLIST_KEY_<Key>: value` under `targets.HelloWorld.settings.base` in `project.yml`.
Only keys without a build setting go in `HelloWorld/Info.plist`.

## Swift packages

```yaml
packages:
  Collections:
    url: https://github.com/apple/swift-collections
    from: 1.1.0
targets:
  HelloWorld:
    dependencies:
      - package: Collections
        product: Collections   # optional when it matches the package name
```
`packages:` is a top-level key. Prefer Apple frameworks; add a package only when it saves
real work.

## Capabilities (entitlements)

```yaml
targets:
  HelloWorld:
    entitlements:
      path: HelloWorld/HelloWorld.entitlements
      properties:
        com.apple.developer.icloud-container-identifiers: [iCloud.com.example.app]
```
Also enable the capability on the App ID at developer.apple.com > Identifiers; the release
profile must include it (the TestFlight workflow fetches a fresh profile, so regenerate the
profile there if signing fails on a missing entitlement).

## New targets (widget, share extension, app clip)

Add a target in `project.yml` (`type: app-extension`, `platform: iOS`, its own source folder,
bundle ID `${APP_BUNDLE_ID}.widget`), embed it from the app with
`dependencies: - target: <Name>`, and add it to `.swiftlint.yml` `included`. Register its
bundle ID (`scripts/asc.sh bundle-ids create --identifier <id> --name <Name>`). Release signing
handles the app target only: in `scripts/testflight.sh`, add `--match-extensions` to
`asc signing fetch` and pass every fetched profile to `asc xcode signing plan` (one `--profile`
each), so each target gets its own profile and the ExportOptions.plist lists them all.

## Check

`scripts/lint.sh` on any OS. On a Mac `scripts/generate.sh && scripts/build.sh`; without
one, XcodeGen errors show up in the first step of the Build & test workflow.
