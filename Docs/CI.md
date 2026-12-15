# CI: the Mac you don't have

Every Mac-only step runs on a GitHub-hosted macOS runner; everything else runs on Linux.

| Workflow | Runner | Starts | Does |
|---|---|---|---|
| **Lint** (`lint.yml`) | ubuntu | push to main, manual | SwiftLint strict, secrets, app.env, metadata limits |
| **Build & test** (`build.yml`) | macOS | push to main (public repos only), manual | lint, generate project, compile app + tests, run unit/UI tests |
| **TestFlight** (`testflight.yml`) | macOS | `v*` tag, manual | archive, sign, upload to TestFlight |
| **Submit for App Review** (`app-store.yml`) | ubuntu | manual | submit a TestFlight build to App Review |
| **App Store metadata** (`metadata.yml`) | ubuntu | manual | upload appstore/metadata |
| **Screenshots** (`screenshots.yml`) | macOS, then ubuntu | manual | capture on simulators, optionally upload |

## Why almost nothing runs on push (a config choice)

macOS minutes are the expensive part of iOS CI: on private repositories GitHub bills them at
a multiple of the Linux rate. Standard GitHub-hosted runners are free on public repositories;
check GitHub's Actions billing page for the image you pick. So by
default only **Lint** (Linux, about a minute) runs on its own, on pushes to `main`, and
**Build & test** too when the repository is public. Start the others from the Actions tab or
with `gh workflow run`; TestFlight also runs when you push a `v*` tag.

To change that, edit the `on:` block of a workflow:

```yaml
on:
  workflow_dispatch:
  pull_request:          # Lint: cheap, a good one to enable
  push:
    branches: [main]     # Build & test on every merge, if minutes allow
```

## Artifacts are public on public repos

Anyone with a GitHub account can download the artifacts of a public repository's runs. So
the TestFlight workflow keeps the signed IPA as an artifact only when the repository is
private. Test results and screenshots are kept either way: don't put anything secret in them.

## Runner

macOS jobs use `runs-on: ${{ vars.MACOS_RUNNER || 'xcode-27' }}`: the GitHub image with
Xcode 27 on macOS 27. Set the repository variable `MACOS_RUNNER` (Settings > Secrets and
variables > Actions > Variables) to use another label, such as `xcode-27-xlarge` or your own
self-hosted Mac (`self-hosted`).

## Reading failures

- Compile errors: the **Compile** step ends with every `error:` line, deduplicated.
- Test failures: the **Test** step ends with the failing expectations; the `test-results`
  artifact has the logs and the `.xcresult` bundle (open it in Xcode on a Mac, or read the logs).
- Signing: see the table at the end of `Docs/SETUP.md`.

From a terminal: `gh run list`, `gh run view <id> --log-failed`, `gh run download <id>`.
