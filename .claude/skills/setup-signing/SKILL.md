---
name: setup-signing
description: First-time Apple setup without a Mac - developer account, bundle ID, App Store Connect app, API key, distribution certificate and the GitHub secrets the release workflows need - and fixing signing failures.
---

# Set up signing (once per app)

For a fresh copy of the template, use the onboarding skill: it asks the questions and runs
`bundle exec fastlane apple_setup`, which registers the bundle ID, creates the certificate
and App Store profile, and can set the GitHub secrets. This skill is the reference and the
fix-it table. Full walkthrough for humans: `Docs/SETUP.md`. You can't click through Apple's
websites for the user; give them the exact page and field, and do the repo side yourself.

## Checklist

1. **app.env**: `APP_BUNDLE_ID` (not `com.example.*`), `APP_TEAM_ID` (10 characters, from
   developer.apple.com > Membership details), `APP_DISPLAY_NAME`. Check:
   `python3 scripts/check_config.py --release`.
2. **Bundle ID** registered: developer.apple.com > Certificates, IDs & Profiles > Identifiers.
3. **App record**: appstoreconnect.apple.com > Apps > + > New App, same bundle ID.
4. **API key** (App Store Connect > Users and Access > Integrations > App Store Connect API,
   role App Manager). Secrets: `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_P8_BASE64`
   (`base64 < AuthKey_XXXX.p8 | tr -d '\n'`).
5. **Certificate**, depending on `SIGNING_MODE` in app.env:
   - `api` (default): `bundle exec fastlane apple_setup` (with `ASC_KEY_PATH`) does it all.
     By hand: `scripts/make_certificate.sh request "Name" email`, upload the CSR as an
     Apple Distribution certificate, download the `.cer`, then
     `scripts/make_certificate.sh p12 signing/distribution.cer`. Secrets:
     `DIST_CERT_P12_BASE64`, `DIST_CERT_PASSWORD`. The profile is created/downloaded by the
     TestFlight lane through the API: nothing else to store.
   - `match`: create an empty private repo for certificates; secrets `MATCH_GIT_URL`,
     `MATCH_PASSWORD` (any strong passphrase), `MATCH_GIT_BASIC_AUTHORIZATION`
     (`echo -n "user:token" | base64`, token with access to that repo). Then run the
     "Signing setup (fastlane match)" workflow once (ask first).
6. Set secrets with `gh secret set NAME` (reads stdin) or in the repo's Settings > Secrets
   and variables > Actions. Never write them into files in the repo.
7. Verify with a TestFlight run (ask first).

## Signing failures

| Message | Fix |
|---|---|
| `Missing App Store Connect API key secrets` | step 4 |
| `Set APP_TEAM_ID` | step 1 |
| `Could not find App ... with bundle identifier` | steps 2-3, exact same bundle ID |
| `Could not create another Distribution certificate` | Apple allows 2-3: revoke an old one at developer.apple.com, redo step 5 |
| `No signing certificate "Apple Distribution" found` / `MAC verification failed` | wrong `DIST_CERT_PASSWORD`, or a .p12 without its private key: redo `make_certificate.sh p12` |
| `Provisioning profile doesn't include ... entitlement` | enable the capability on the App ID, delete the old App Store profile on developer.apple.com, run again |
| `401` / `NOT_AUTHORIZED` | API key revoked or role too low; key content must be the base64 of the whole .p8 |
