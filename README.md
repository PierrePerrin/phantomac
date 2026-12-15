<h1 align="center">🎩 Phantomac</h1>

<p align="center">
  <b>Build native iOS apps without a Mac.</b><br>
  An open-source, AI-ready SwiftUI template that compiles, signs and ships to TestFlight from GitHub Actions.<br>
  No Mac to buy, and no CI bill on public repos.
</p>

<p align="center">
  <a href="https://github.com/PierrePerrin/phantomac/actions/workflows/lint.yml"><img alt="Lint" src="https://github.com/PierrePerrin/phantomac/actions/workflows/lint.yml/badge.svg?branch=main"></a>
  <a href="https://github.com/PierrePerrin/phantomac/actions/workflows/build.yml"><img alt="Build &amp; test" src="https://github.com/PierrePerrin/phantomac/actions/workflows/build.yml/badge.svg?branch=main"></a>
  <a href="https://codespaces.new/PierrePerrin/phantomac"><img alt="Open in GitHub Codespaces" src="https://github.com/codespaces/badge.svg" height="20"></a>
</p>

<p align="center">
  🤖 <b>AI-ready:</b> works out of the box with Codex, Copilot, Cursor, Gemini, Claude Code and any agent that reads <code>AGENTS.md</code>.
</p>

---

Phantomac is an **AI-ready template**: it is built so a coding agent can do the work with you.
Open your copy in your agent of choice and say *"onboard me"*: it names your app, sets up your
Apple certificate and provisioning profile, and gets you to TestFlight. After that, `AGENTS.md`
and 10 ready-made skills tell the agent how to add features, lint, test, release and update
the App Store page, all without Xcode.

Write Swift on Linux, Windows, an iPad or in a Codespace. Lint locally. Let GitHub's macOS
runners do what only a Mac can: generate the project, compile, run the tests on simulators,
take the App Store screenshots, sign and upload.

## What's inside

| | |
|---|---|
| 📱 **Hello World app** | SwiftUI, Swift 6 (main-actor by default), iPhone + iPad, iOS 26+, English + French |
| 🧹 **Lint anywhere** | SwiftLint strict + secret scan + config and App Store text checks, runs on Linux (`scripts/lint.sh`) |
| 🔨 **Build & test** | XcodeGen project, compile check, unit tests (Swift Testing), UI tests (XCTest) on a macOS runner |
| 🚀 **Deploy** | [asc](https://github.com/rorkai/App-Store-Connect-CLI), the App Store Connect CLI: sign, upload to TestFlight, submit for App Review. One binary, no Ruby |
| 🖼️ **Screenshots** | UI test captures iPhone 6.9" + iPad 13" per language, uploads to App Store Connect |
| 📝 **Metadata** | App Store texts in git (`appstore/metadata`), length checks, upload from Linux |
| 🤖 **AI ready, any agent** | `AGENTS.md` + 10 portable skills (Agent Skills format) for Codex, Copilot, Cursor, Gemini, Claude and others |
| 🧭 **AI onboarding** | "Onboard me": your agent renames the app, registers the bundle ID, makes the certificate and profile, sets the secrets |
| 💸 **Free CI on public repos** | GitHub's standard macOS runners cost nothing on public repositories. On private ones every workflow is manual or tag-triggered: no surprise minutes |

## Quick start

**On an iPad, or anywhere without tools installed:** **Use this template** > **Open in a
codespace**. The dev container (`.devcontainer/`) brings gh, jq and openssl and runs the
lint once, so you can start the onboarding right away. Just looking around? The
**Open in GitHub Codespaces** badge above opens Phantomac itself.

**With a coding agent:** use this template, open your copy, and start the onboarding from the
repository folder with your agent:

| Agent | Command |
|---|---|
| Claude Code | `claude "/onboarding"` |
| Codex CLI | `codex "Onboard me: follow .agents/skills/onboarding/SKILL.md"` |
| Gemini CLI | `gemini -i "Onboard me: follow .agents/skills/onboarding/SKILL.md"` |
| GitHub Copilot CLI | `copilot -i "Onboard me: follow .agents/skills/onboarding/SKILL.md"` |
| Cursor CLI | `cursor-agent "Onboard me: follow .agents/skills/onboarding/SKILL.md"` |
| Any editor chat (Copilot, Cursor, Antigravity, Windsurf...) | type *Onboard me: follow .agents/skills/onboarding/SKILL.md* |

The [onboarding skill](.agents/skills/onboarding/SKILL.md) asks for your app's name and bundle
ID, renames everything, then (with an App Store Connect API key) registers the bundle ID, creates the distribution certificate and App Store provisioning
profile, and sets the GitHub secrets. The one thing Apple keeps for the website, creating
the App Store Connect app, it walks you through field by field.

**By hand:**

1. **Use this template** (top of this page) and clone your copy.
2. Make it yours: edit [`app.env`](app.env), the one config file (display name, bundle ID, team ID, version), or
   ```sh
   scripts/rename_app.sh NoteBox --display-name "Note Box" --bundle-id com.you.notebox
   ```
3. Check it, on any OS:
   ```sh
   scripts/lint.sh
   ```
4. Compile and test: Actions > **Build & test** > Run workflow.
5. Ship: follow [Docs/SETUP.md](Docs/SETUP.md) once (Apple account, API key, then
   `scripts/apple_setup.sh --set-secrets` for the bundle ID, certificate and profile, GitHub secrets),
   then push a tag:
   ```sh
   git tag v1.0.0 && git push origin v1.0.0
   ```

## Workflows

Lint, Build & test, TestFlight, Submit for App Review, App Store metadata and Screenshots.
Nothing runs on push by default because macOS minutes cost money on
private repos: start them from the Actions tab, or push a `v*` tag for TestFlight.
[Docs/CI.md](Docs/CI.md) lists the runners and shows how to turn on `pull_request` for Lint.

## Scripts

```sh
scripts/lint.sh [--fix] [--release]   # any OS
scripts/bump_version.sh patch         # any OS
scripts/rename_app.sh Name            # any OS
scripts/apple_setup.sh                # any OS: bundle ID, certificate, profile, secrets
scripts/appstore.sh metadata          # any OS: upload the App Store texts (also screenshots, submit)
scripts/asc.sh <command>              # any OS: the App Store Connect CLI (asc), pinned in app.env
scripts/make_certificate.sh request   # any OS (openssl): the certificate by hand
scripts/generate.sh                   # macOS: Xcode project from project.yml
scripts/build.sh                      # macOS: compile for the simulator
scripts/test.sh [unit|ui|all]         # macOS: run tests
scripts/screenshots.sh                # macOS: App Store screenshots
scripts/testflight.sh                 # macOS: archive, sign, upload to TestFlight
```

## Working with AI agents

One guide, [`AGENTS.md`](AGENTS.md), and one set of skills, [`.agents/skills/`](.agents/skills),
in the open [Agent Skills](https://agentskills.io) format (a folder with a `SKILL.md`):

| Agent | Reads the guide from | Finds the skills in |
|---|---|---|
| Codex | `AGENTS.md` | `.agents/skills/` |
| Cursor, Aider, Zed, Jules and other `AGENTS.md` readers | `AGENTS.md` | `.agents/skills/`, through the skill list in `AGENTS.md` |
| Gemini CLI, Antigravity | `GEMINI.md` → `AGENTS.md` | `.agents/skills/` |
| GitHub Copilot | `AGENTS.md`, `.github/copilot-instructions.md` | `.claude/skills/` |
| Claude Code | `CLAUDE.md` → `AGENTS.md` | `.claude/skills/` |

There is one copy of each skill: `.claude/skills` is a symlink to `.agents/skills`. On Windows,
clone with symlinks on (`git clone -c core.symlinks=true ...`, Developer Mode enabled), or the
link arrives as a plain text file and Claude Code and Copilot won't see the skills.

`onboarding` · `rename-app` · `add-feature` · `add-file-to-project` · `lint` · `run-ci` ·
`release` · `metadata` · `screenshots` · `localize`

They teach an agent with no Mac to add code without touching the `.xcodeproj`, lint on Linux,
ask before spending CI minutes, and read compile errors back from GitHub Actions.

## Made with it

Phantomac comes out of the tooling behind these apps, all built and shipped from GitHub Actions
by one developer:

| | App | |
|---|---|---|
| 🌐 | **[Vysio](https://vysio.app)** | A desktop-class browser for iPad and iPhone |
| 📂 | **[Drowp](https://drowp.app)** | Your files, sorted by day and kind ([App Store](https://apps.apple.com/us/app/drowp-your-files-sorted/id6843018556)) |
| ✨ | **[Pulse](https://pulsecleaner.app)** | An honest photo cleaner that works on device |

More at [3.14 Studio](https://314studio.app).

## Requirements

- To write code: any editor, Bash, Git (on Windows: WSL or Git Bash). `jq` and `openssl` for the
  Apple setup and uploads; `scripts/asc.sh` downloads asc itself.
- To ship: a paid Apple Developer Program membership.
- A Mac is optional: with one, every script also runs locally (Xcode 27, `brew install xcodegen`).

## License

[MIT](LICENSE). Not affiliated with or endorsed by Apple. iOS, Xcode, TestFlight and App Store are
trademarks of Apple Inc. The sample app icon is the 🎩 from Noto Color Emoji ([SIL OFL 1.1](https://github.com/googlefonts/noto-emoji)).
