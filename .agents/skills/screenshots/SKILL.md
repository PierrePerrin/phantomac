---
name: screenshots
description: Change which screens the App Store screenshots show, capture them on simulators via GitHub Actions, and upload them to App Store Connect.
---

# App Store screenshots

## How it works

1. `HelloWorldUITests/ScreenshotTests.swift` drives the app and calls `save("NN-Scene")` for
   each screen. It runs only from the `HelloWorldScreenshots` scheme.
2. `scripts/screenshots.sh` (macOS) builds once, then runs the test on the newest iPhone Pro
   Max (6.9") and iPad Pro 13" simulators, per language, with a clean 9:41 status bar. PNGs
   land in `dist/screenshots/<iphone|ipad>/<App Store locale>/NN-Scene.png`.
3. `scripts/appstore.sh screenshots` (any OS, through asc) replaces the version's 6.9" iPhone
   and 13" iPad screenshots in App Store Connect with them.

## Change the scenes

Edit `testScreenshots()`: navigate with accessibility identifiers, then `try save("03-Name")`.
Numbers set the order. Seed demo data through launch arguments the app reads (for example
`app.launchArguments += ["-demo-data", "YES"]` and `UserDefaults.standard.bool(forKey: "demo-data")`)
rather than tapping through long flows.

## Capture (ask first; macOS runner minutes)

```sh
gh workflow run screenshots.yml --ref main -f devices=iphone,ipad -f languages=en,fr -f upload=false
gh run download <run-id> -n screenshots    # look at them before uploading
```

Then run again with `-f upload=true`, or locally on a Mac:
`scripts/screenshots.sh --languages en,fr && scripts/appstore.sh screenshots`.

Captioned "marketing" frames are not built in: add a step after `scripts/screenshots.sh` that
rewrites `dist/screenshots/` (ImageMagick works on Linux). Keep the App Store sizes
(`scripts/asc.sh screenshots sizes`), or the upload refuses them.
