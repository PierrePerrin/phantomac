# Agent instructions (Phantomac)

Phantomac is a template for native iOS apps (SwiftUI) built **without a Mac**: you edit code
anywhere (Linux, Windows, Codespaces, an iPad), and everything that needs Xcode runs on
GitHub Actions macOS runners. This file is for every coding agent (Codex, Copilot, Cursor,
Gemini, Claude, Antigravity, Aider...). Read it before changing anything.

**Skills** are step-by-step recipes in the open Agent Skills format: `.agents/skills/<name>/SKILL.md`.
When a task matches a skill below, open its `SKILL.md` and follow it, even if your tool does
not load skills by itself. `.claude/skills` is a symlink to `.agents/skills` (Claude Code and
Copilot look there), so there is one copy: edit `.agents/skills/`.

**First run:** if `app.env` still has `APP_BUNDLE_ID=com.example...`, this is a fresh copy of
the template. Offer the **onboarding** skill before anything else. The README lists the
command that starts it in each agent (`claude "/onboarding"`, `codex "Onboard me: follow
.agents/skills/onboarding/SKILL.md"`, ...).

## Where you are

You are probably **not on a Mac**. Check with `uname -s`:

- `Linux` (or anything but `Darwin`): you can edit Swift, run `scripts/lint.sh`, run the Bash
  tooling (asc for App Store Connect included), and start or read GitHub workflows. You cannot compile, run tests or
  open a simulator. CI is the first compiler: say so when you hand over uncompiled work.
- `Darwin` with Xcode: every script works locally (`scripts/build.sh`, `scripts/test.sh`).

## Layout

| Path | What |
|---|---|
| `app.env` | **The one config file**: target name, display name, bundle ID, team ID, version, iOS target |
| `project.yml` | XcodeGen spec (source of truth for the Xcode project; `${...}` values come from app.env) |
| `HelloWorld/` | App sources. `App/` Swift files, `Resources/` assets, string catalog, privacy manifest |
| `HelloWorldTests/` | Unit tests (Swift Testing: `@Test`, `#expect`) |
| `HelloWorldUITests/` | UI tests (XCTest) and `ScreenshotTests.swift` (App Store screenshots) |
| `scripts/` | Everything you run: lint, build, test, screenshots, version bump, rename, certificate |
| `appstore/metadata/` | App Store texts (name, description, keywords, What's New, review contact), uploaded with asc |
| `.github/workflows/` | Lint, Build & test, TestFlight, Submit for App Review, Metadata, Screenshots |
| `Docs/` | `SETUP.md` (accounts, secrets, signing, signing failures), `CI.md` (workflows, costs) |
| `.agents/skills/` | Agent skills (`.claude/skills` is a symlink to it) |

## Rules

1. **Never edit or commit `*.xcodeproj`.** It is generated from `project.yml` and git-ignored.
   New Swift files need no project change: any file under `HelloWorld/` is in the app target
   (see the add-file-to-project skill). Change build settings, targets, packages or
   capabilities in `project.yml`.
2. **Settings live in `app.env`.** Don't hard-code the bundle ID, team ID, app name or version
   anywhere else. `scripts/bump_version.sh` changes the version.
3. **Run `scripts/lint.sh` before every commit.** It works on Linux. SwiftLint is strict
   (warnings fail): file 400 lines warning / 600 error, type body 250 / 400, function body
   60 / 100, line 130 / 200. Fix violations; don't disable rules.
4. **Don't start GitHub workflows unless the user asks.** macOS runner minutes are billed on
   private repos. Every workflow is manual (`workflow_dispatch`) or tag-triggered on purpose.
   The run-ci skill says how to start one and read its logs when asked.
5. **Never commit secrets**: `.p8`, `.p12`, `.cer`, `.mobileprovision`, `.env`, API keys,
   passwords. They go in GitHub secrets (Docs/SETUP.md). `scripts/check_no_secrets.sh` checks.
6. **Swift 6 with main-actor default isolation.** App code is `@MainActor` unless marked
   `nonisolated`; UI tests are `nonisolated` (methods that drive the app say `@MainActor`).
   Prefer SwiftUI, Observation (`@Observable`), async/await and Apple frameworks over
   third-party dependencies.
7. **User-facing text goes in `HelloWorld/Resources/Localizable.xcstrings`**, with every
   language listed in `project.yml` (`en`, `fr` to start). Use `Text("Key")`/`String(localized:)`;
   `Text(verbatim:)` only for text that must not be translated.
8. **Keep logic out of views** so unit tests cover it without a simulator (see
   `HatTipCounter.swift` and its tests). Give interactive views an `accessibilityIdentifier`
   so UI tests find them.
9. **Commits:** Conventional Commits (`feat:`, `fix:`, `chore:`, `docs:`), small and focused.
   Work on a branch and open a pull request; don't push to `main` directly unless asked.

## Commands

```sh
scripts/lint.sh                 # any OS: SwiftLint + secrets + app.env + metadata checks
scripts/lint.sh --fix           # let SwiftLint fix what it can first
scripts/generate.sh             # macOS: generate HelloWorld.xcodeproj
scripts/build.sh                # macOS: compile app + tests for the simulator
scripts/test.sh [unit|ui|all]   # macOS: run tests on a simulator
scripts/screenshots.sh          # macOS: App Store screenshots into dist/screenshots
scripts/bump_version.sh patch   # any OS: 1.0.0 -> 1.0.1 in app.env
scripts/rename_app.sh NewName   # any OS: rename the target everywhere
scripts/testflight.sh           # macOS: archive, sign, upload to TestFlight
scripts/appstore.sh metadata|screenshots|submit   # any OS: App Store Connect uploads, App Review
scripts/apple_setup.sh          # any OS: bundle ID, certificate, profile, secrets (onboarding)
scripts/asc.sh <command>        # any OS: the App Store Connect CLI, pinned in app.env
```

Without a Mac, the macOS commands run in the **Build & test**, **Screenshots** and
**TestFlight** workflows (Docs/CI.md).

## Skills

| Skill | Use it to |
|---|---|
| `onboarding` | Make a fresh copy yours: name, bundle ID, Apple setup (certificate, profile), secrets |
| `rename-app` | Rename the target, display name, bundle ID or team ID |
| `add-feature` | Add a screen or feature end to end (code, strings, tests, lint) |
| `add-file-to-project` | Add Swift files, resources, packages, targets or capabilities |
| `lint` | Run and fix the checks that need no Mac |
| `run-ci` | Compile and test on GitHub Actions, read the results (only when asked) |
| `release` | Bump the version, ship to TestFlight, submit to App Review |
| `metadata` | Edit and upload the App Store texts |
| `screenshots` | Change, capture and upload App Store screenshots |
| `localize` | Add a language or translate strings |
