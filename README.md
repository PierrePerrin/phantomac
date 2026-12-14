<p align="center">
  <img src=".github/assets/phantomac-mark-transparent.svg" width="160" alt="Phantomac logo: a top hat over a domino mask">
</p>

<h1 align="center">🎩 Phantomac</h1>

<p align="center">
  <b>Build native iOS apps without a Mac.</b><br>
  An open-source SwiftUI template that compiles, signs and ships to TestFlight from GitHub Actions.
</p>

---

Write Swift on Linux, Windows, an iPad or in a Codespace. Lint locally. Let GitHub's macOS
runners do what only a Mac can: generate the project, compile, run the tests on simulators,
take the App Store screenshots, sign and upload. Coding agents get the same map: `AGENTS.md`
and ready-made skills tell them how to work here without Xcode.

## What's inside

| | |
|---|---|
| 📱 **Hello World app** | SwiftUI, Swift 6 (main-actor by default), iPhone + iPad, iOS 26+, English + French |
| 🧹 **Lint anywhere** | SwiftLint strict + secret scan + config and App Store text checks, runs on Linux (`scripts/lint.sh`) |
| 🔨 **Build & test** | XcodeGen project, compile check, unit tests (Swift Testing), UI tests (XCTest) on a macOS runner |
| 🚀 **Deploy** | fastlane: archive, sign (API or match), upload to TestFlight, submit for App Review |
| 🖼️ **Screenshots** | UI test captures iPhone 6.9" + iPad 13" per language, uploads to App Store Connect |
| 📝 **Metadata** | App Store texts in git (`fastlane/metadata`), length checks, upload from Linux |
| 🤖 **AI ready** | `AGENTS.md`, `CLAUDE.md`, Copilot instructions, 9 skills in `.claude/skills/` |
| 💸 **Pay-as-you-go CI** | every workflow is manual or tag-triggered: no surprise macOS minutes |

## Quick start

1. **Use this template** (top of this page) and clone your copy.
2. Make it yours: edit [`app.env`](app.env), the one config file (display name, bundle ID, team ID, version), or
   ```sh
   python3 scripts/rename_app.py NoteBox --display-name "Note Box" --bundle-id com.you.notebox
   ```
3. Check it, on any OS:
   ```sh
   scripts/lint.sh
   ```
4. Compile and test: Actions > **Build & test** > Run workflow.
5. Ship: follow [Docs/SETUP.md](Docs/SETUP.md) once (Apple account, API key, certificate made with
   `openssl`, GitHub secrets), then push a tag:
   ```sh
   git tag v1.0.0 && git push origin v1.0.0
   ```

## Workflows

| Workflow | Runner | Starts |
|---|---|---|
| Lint | Linux | manual |
| Build & test | macOS | manual (tests: none / unit / ui / all) |
| TestFlight | macOS | `v*` tag or manual |
| Submit for App Review | Linux | manual |
| App Store metadata | Linux | manual |
| Screenshots | macOS + Linux | manual |
| Signing setup (match) | macOS | manual, once |

Nothing runs on push by default because macOS minutes cost money on private repos. Turning on
`pull_request` for Lint (or more) is a one-line change: see [Docs/CI.md](Docs/CI.md).

## Scripts

```sh
scripts/lint.sh [--fix] [--release]   # any OS
scripts/bump_version.sh patch         # any OS
python3 scripts/rename_app.py Name    # any OS
scripts/make_certificate.sh request   # any OS (openssl): distribution certificate without a Mac
scripts/generate.sh                   # macOS: Xcode project from project.yml
scripts/build.sh                      # macOS: compile for the simulator
scripts/test.sh [unit|ui|all]         # macOS: run tests
scripts/screenshots.sh                # macOS: App Store screenshots
```

## Working with AI agents

[`AGENTS.md`](AGENTS.md) is the guide every agent reads first (Claude Code reads it through
`CLAUDE.md`, Copilot through `.github/copilot-instructions.md`). Skills in
[`.claude/skills/`](.claude/skills):

`add-feature` · `add-file-to-project` · `lint` · `run-ci` · `release` · `metadata` ·
`screenshots` · `localize` · `setup-signing`

They teach an agent with no Mac to add code without touching the `.xcodeproj`, lint on Linux,
ask before spending CI minutes, and read compile errors back from GitHub Actions.

## Layout

```
app.env                 the one config file
project.yml             XcodeGen spec (the .xcodeproj is generated, never committed)
HelloWorld/             app sources and resources
HelloWorldTests/        unit tests
HelloWorldUITests/      UI tests + ScreenshotTests
fastlane/               Fastfile lanes + App Store metadata
scripts/                lint, build, test, screenshots, release helpers
.github/workflows/      CI
.claude/skills/         agent skills
Docs/                   SETUP, CI, RELEASES
```

## Requirements

- To write code: any editor, Python 3, Bash, Git. Ruby 3.4 + Bundler only to run fastlane yourself.
- To ship: a paid Apple Developer Program membership.
- A Mac is optional: with one, every script also runs locally (Xcode 27, `brew install xcodegen swiftlint`).

## License

[MIT](LICENSE). Not affiliated with or endorsed by Apple. iOS, Xcode, TestFlight and App Store are
trademarks of Apple Inc.
