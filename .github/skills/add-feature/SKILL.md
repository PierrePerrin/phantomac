---
name: add-feature
description: Add a screen, feature or behavior to the iOS app end to end (Swift code, strings, unit and UI tests, lint), working without a Mac.
---

# Add a feature

Works on any OS. On Linux you can't compile: write carefully, lint, and say the code is
uncompiled until the Build & test workflow has run.

## 1. Plan the files

- Logic (state, rules, parsing, networking) goes in its own type under `HelloWorld/App/`
  (or a new folder such as `HelloWorld/Features/<Feature>/`), not inside the view.
- Views are SwiftUI. One main type per file, file named after it.
- Shared state: an `@Observable` class (`import Observation`), owned with `@State` in the view
  that creates it and passed down, or put in the environment.
- Everything is `@MainActor` by default (`SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`). Mark
  pure helpers `nonisolated` when they run off the main actor; use `async`/`await`, not
  completion handlers.

## 2. Write the code

- New files are picked up automatically (XcodeGen globs the folders). Never touch
  `*.xcodeproj`. See the add-file-to-project skill for resources, packages and capabilities.
- Give every control the UI tests will use an `.accessibilityIdentifier("...")`.
- Every string a user sees: `Text("Some text")`, `Button("Title") {}`, `String(localized:)`.
  Then add the key to `HelloWorld/Resources/Localizable.xcstrings` with a translation for
  every language in `project.yml` (see the localize skill). Interpolations become format
  specifiers in the key: `Text("Hats tipped: \(count)")` is `"Hats tipped: %lld"`.
- Needs a permission (camera, location, photos)? Add its usage text in `project.yml` under the
  app target's settings, e.g. `INFOPLIST_KEY_NSCameraUsageDescription: "..."`, and update
  `HelloWorld/Resources/PrivacyInfo.xcprivacy` if the API is a required-reason API.

## 3. Test it

- Unit tests in `HelloWorldTests/`, Swift Testing:
  ```swift
  @testable import HelloWorld
  import Testing

  struct ThingTests {
      @Test("What it checks")
      func something() {
          #expect(Thing().value == 1)
      }
  }
  ```
- UI tests in `HelloWorldUITests/` (XCTest), only for flows that need the real UI. Methods
  that drive the app are `@MainActor`. Find elements by accessibility identifier, never by
  localized text. Launch with `-AppleLanguages (en)` like `HelloWorldUITests.swift` does.
- If the feature changes what the App Store screenshots should show, update
  `HelloWorldUITests/ScreenshotTests.swift` (screenshots skill).

## 4. Check

```sh
scripts/lint.sh          # must pass, on any OS
scripts/build.sh         # macOS only
scripts/test.sh all      # macOS only
```

Without a Mac: commit on a branch, open a PR, and tell the user the code is uncompiled.
Offer to run the Build & test workflow (run-ci skill); only start it if they say yes.
