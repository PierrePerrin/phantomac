# Setup: from template to TestFlight without a Mac

Everything here happens in a web browser and a terminal on any OS. Linting, building and
testing need none of it: only signing and uploading do.

Using a coding agent? Ask it to "onboard me": the onboarding skill
(`.agents/skills/onboarding/SKILL.md`) does these steps with you.

## 0. Accounts you need (and what each costs)

| Account | Needed for | If you don't have it |
|---|---|---|
| GitHub (free) | your copy, CI | https://github.com/signup |
| Apple Account (free) | everything Apple | https://account.apple.com, with two-factor authentication |
| Apple Developer Program (99 USD/year) | signing, TestFlight, App Store | https://developer.apple.com/programs/enroll/ (individual: hours to 2 days; organization: needs a D-U-N-S number) |

Steps 1 and 6, and the Build & test workflow, need no Apple membership: start while enrollment
is pending.

## 1. Make it yours

1. **Use this template** on GitHub, clone your copy.
2. Rename the app (optional; it starts as `HelloWorld`):
   ```sh
   scripts/rename_app.sh NoteBox --display-name "Note Box" --bundle-id com.you.notebox --team-id ABCDE12345
   ```
   or edit `app.env` by hand. `scripts/lint.sh` checks it.

## 2. Apple Developer Program

You need a paid membership (developer.apple.com/programs). Your **Team ID** is on
developer.apple.com > Account > Membership details: put it in `APP_TEAM_ID`.

## 3. Bundle ID and app record

1. developer.apple.com > Certificates, IDs & Profiles > **Identifiers** > + > App IDs > App:
   description, explicit bundle ID = `APP_BUNDLE_ID`, plus any capabilities the app uses.
2. appstoreconnect.apple.com > **Apps** > + > New App: platform iOS, name, primary language,
   the same bundle ID, any SKU.

## 4. App Store Connect API key

appstoreconnect.apple.com > Users and Access > **Integrations** > App Store Connect API >
Team Keys > +, access **App Manager**. Download the `.p8` (only once), note the **Key ID** and the
**Issuer ID**. `scripts/apple_setup.sh --set-secrets` (step 5) can store them for you; by hand, as repository secrets (Settings > Secrets and variables > Actions,
or the GitHub CLI):

```sh
gh secret set ASC_KEY_ID --body "XXXXXXXXXX"
gh secret set ASC_ISSUER_ID --body "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx"
base64 < AuthKey_XXXXXXXXXX.p8 | tr -d '\n' | gh secret set ASC_PRIVATE_KEY_B64
```

## 5. Bundle ID, certificate and profile, automatically

With the API key from step 4, `jq`, `openssl` and the GitHub CLI, on any OS:

```sh
export ASC_KEY_ID=XXXXXXXXXX ASC_ISSUER_ID=xxxxxxxx-... ASC_PRIVATE_KEY_PATH="$HOME/Downloads/AuthKey_XXXXXXXXXX.p8"
scripts/apple_setup.sh --set-secrets
```

Everything that talks to Apple goes through the [App Store Connect CLI](https://github.com/rorkai/App-Store-Connect-CLI)
(`asc`, MIT). `scripts/asc.sh` downloads the version pinned in `app.env` (`ASC_VERSION`) on
first use and checks its checksum, so there is nothing to install. It turns asc's usage
telemetry off unless you set `ASC_TELEMETRY_DISABLED=0`.

It registers the bundle ID (if step 3.1 wasn't done), checks the App Store Connect app
exists (Apple's API can't create it: step 3.2 stays manual), creates an Apple Distribution
certificate from a private key kept in `signing/`, creates the App Store provisioning profile,
and with `--set-secrets` stores all five secrets with the GitHub CLI. Run it again any time;
it reuses what exists. The manual route follows.

## 5b. Distribution certificate by hand

No Keychain Access needed; `openssl` does it:

```sh
scripts/make_certificate.sh request "Your Name" you@example.com
# upload signing/distribution.certSigningRequest at
# developer.apple.com > Certificates > + > Apple Distribution, download the .cer into signing/
scripts/make_certificate.sh p12 signing/distribution.cer
# it prints the two commands that store DIST_CERT_P12_BASE64 and DIST_CERT_PASSWORD
```

`scripts/testflight.sh` then downloads (or creates) the App Store provisioning profile through
the API on every run. Keep `signing/distribution.key` safe or delete `signing/` once the secrets
are stored: the secret holds a copy.

## 6. App Store texts

Edit `appstore/metadata/` (name, subtitle, description, keywords, URLs, review contact, category) and
remove every `TODO`. `scripts/lint.sh --release` must pass before the upload workflows run.

## 7. First build

Actions > **TestFlight** > Run workflow (or `git tag v1.0.0 && git push origin v1.0.0`).
In about 10 minutes the build is in App Store Connect; once processed, add testers in
TestFlight. Before the first App Review, fill in on the App Store Connect website what the
API can't: App Privacy, age rating, pricing and availability.

## Secrets summary

| Secret | Needed by |
|---|---|
| `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_PRIVATE_KEY_B64` | TestFlight, App Review, Metadata, Screenshots upload |
| `DIST_CERT_P12_BASE64`, `DIST_CERT_PASSWORD` | TestFlight |

Optional repository **variable** `MACOS_RUNNER`: the macOS runner label (default `xcode-27`).

## Signing failures

| Message | Fix |
|---|---|
| `missing authentication: environment credentials are incomplete` | step 4 |
| `Set APP_TEAM_ID` | step 2 (`scripts/check_config.sh --release` checks app.env) |
| `No App Store Connect app has the bundle ID` | step 3, with exactly the same bundle ID |
| `Apple refused a new distribution certificate` | Apple allows only a few: revoke an unused one at developer.apple.com, redo step 5 |
| `No signing certificate "Apple Distribution" found` / `MAC verification failed` | wrong `DIST_CERT_PASSWORD`, or a .p12 without its private key: redo `make_certificate.sh p12` |
| `The profile doesn't fit the app target` / `doesn't include ... entitlement` | the App Store profile predates the certificate or a capability: delete it on developer.apple.com, run again (it is recreated) |
| `401` / `NOT_AUTHORIZED` | API key revoked or role too low; `ASC_PRIVATE_KEY_B64` must be the base64 of the whole .p8 |
