---
name: run-ci
description: Compile, test or ship on GitHub Actions macOS runners when there is no Mac, and read the results. Only start a workflow when the user asks; macOS minutes cost money.
---

# Run CI

**Ask before starting any workflow.** macOS runner minutes are billed on private repos (and
count against limits on public ones). Lint locally first; it's free.

## Workflows

| Workflow file | Runner | Does | Inputs |
|---|---|---|---|
| `lint.yml` | Linux | `scripts/lint.sh` | none |
| `build.yml` | macOS | lint, compile app + tests, run tests | `tests`: none, unit, ui, all |
| `testflight.yml` | macOS | archive, sign, upload (also on `v*` tags) | `build_number` |
| `app-store.yml` | Linux | submit a TestFlight build for review | `build_number`, `automatic_release` |
| `metadata.yml` | Linux | upload fastlane/metadata | none |
| `screenshots.yml` | macOS + Linux | capture, optionally upload | `devices`, `languages`, `upload` |
| `match-bootstrap.yml` | macOS | create match certificate/profile (once) | none |

The macOS runner label is `xcode-27` unless the repository variable `MACOS_RUNNER` says
otherwise.

## Start one (with the GitHub CLI)

```sh
git push -u origin HEAD                      # the workflow runs the pushed commit
gh workflow run build.yml --ref "$(git branch --show-current)" -f tests=unit
gh run list --workflow build.yml --limit 3   # find the run id
gh run watch <run-id> --exit-status          # or poll: gh run view <run-id>
```

With only the REST API: `gh api -X POST repos/{owner}/{repo}/actions/workflows/build.yml/dispatches -f ref=<branch> -f inputs[tests]=unit`.

## Read the result

```sh
gh run view <run-id> --log-failed | tail -200
gh run download <run-id> -n test-results    # logs + .xcresult when tests failed
```

- Compile errors: lines with `error:` (`scripts/build.sh` prints them sorted at the end).
- Test failures: lines with `recorded an issue` (Swift Testing) or `XCTAssert` (XCTest).
- XcodeGen errors appear in the "Compile" step before any Swift is compiled: fix `project.yml`.

Fix, lint, push, and ask before running again. Re-run only what failed
(`tests=unit` when only unit tests failed).
