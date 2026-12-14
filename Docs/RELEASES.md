# Releases

| What | Where |
|---|---|
| Version (`1.2.0`) | `APP_VERSION` in `app.env`, changed with `scripts/bump_version.sh` |
| Build number | automatic: highest build in App Store Connect + 1 (or the TestFlight workflow's `build_number` input) |
| What's New | `fastlane/metadata/<locale>/release_notes.txt` |
| Tag | `v<APP_VERSION>` on the commit that was shipped |

## Ship a version

1. `scripts/bump_version.sh minor` and write the What's New in every locale.
2. `scripts/lint.sh --release`, commit, merge to `main`.
3. `git tag v1.1.0 && git push origin v1.1.0`: the TestFlight workflow archives and uploads.
4. Test the build in TestFlight.
5. Upload texts (App Store metadata workflow) and screenshots if they changed.
6. Run **Submit for App Review** (optionally `automatic_release`).
7. After it goes live, bump the version on `main` so the next TestFlight builds are the next
   version.

The tag check in the TestFlight workflow refuses a tag that doesn't match `APP_VERSION`.
