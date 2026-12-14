---
name: onboarding
description: First-run setup of a fresh copy of the template - ask the user about their app, rename it, set the bundle ID and team, register the bundle ID, guide them through creating the App Store Connect app, make the certificate and provisioning profile, set the GitHub secrets. Use when app.env still has com.example, or the user says set up, onboard, start, make it mine.
---

# Onboarding: from template to "ready to ship"

Goal: in one conversation, the user's copy has their app name, bundle ID and team, and
everything Apple needs is created, so the TestFlight workflow can run. Works on any OS.

Talk to the user in plain words; they may never have shipped an iOS app. Do the repo work
yourself. Apple websites are the user's part: give the exact URL, button and value to type.
Ask one group of questions at a time. Don't start GitHub workflows without a yes.

## 0. Where things stand

```sh
python3 scripts/check_config.py --release   # what is still the example
git remote -v                               # their GitHub repo
command -v gh ruby bundle                   # tools available here
```

## 1. Ask about the app

Ask, with a suggestion for each based on what they told you:

1. **App name** shown under the icon (max 30 characters), e.g. "Note Box".
2. **Code name** for the Xcode target: the app name in PascalCase without spaces ("NoteBox").
3. **Bundle ID**: reverse domain they own or their name, lowercase, e.g. `com.janedoe.notebox`.
   It can never change once the app exists on the App Store.
4. **Team ID**: 10 characters at https://developer.apple.com/account > Membership details.
   No paid Apple Developer Program membership yet? They can still rename and build; signing
   waits. Enrolling: https://developer.apple.com/programs/enroll/ (takes up to 48 hours).
5. **Languages** beyond English (French is included; remove it or add others with the
   localize skill).

## 2. Rename and configure

```sh
python3 scripts/rename_app.py NoteBox --display-name "Note Box" --bundle-id com.janedoe.notebox --team-id ABCDE12345
```

Then update the App Store texts with the new name: `fastlane/metadata/*/name.txt` (the App
Store name can differ from the Home Screen name; it must be unique on the store), and replace
the sample description. Replace the README's template intro with a short one about their app
if they want. Check and commit on a branch:

```sh
scripts/lint.sh
git switch -c setup/onboarding && git add -A && git commit -m "chore: make the template NoteBox"
```

## 3. App Store Connect API key (the user, in a browser)

Tell them:

> Open https://appstoreconnect.apple.com/access/integrations/api, choose Team Keys, click +,
> name it "CI", access **App Manager**, Generate. Download the .p8 file (Apple lets you
> download it only once) and tell me the **Key ID** and the **Issuer ID** shown on that page.

Have them put the .p8 file somewhere outside the repo, or in `signing/` (git-ignored). Never
paste the key's contents into the chat or a committed file.

## 4. Apple setup (automatic)

Needs Ruby 3.4+ and Bundler (`bundle install` once). Then:

```sh
ASC_KEY_ID=XXXXXXXXXX ASC_ISSUER_ID=xxxxxxxx-... ASC_KEY_PATH=/path/AuthKey_XXXXXXXXXX.p8 \
  bundle exec fastlane apple_setup
```

It is safe to run again; it reuses what exists. It:

1. registers the bundle ID (Certificates, IDs & Profiles > Identifiers),
2. checks the App Store Connect app exists,
3. creates an Apple Distribution certificate from a new private key in `signing/`, and a
   `.p12` with a random password (`SIGNING_MODE=api`),
4. creates the App Store provisioning profile for that bundle ID and certificate,
5. lists the GitHub secrets, or sets them with `set_secrets:true` (needs `gh auth login`;
   ask the user before setting secrets on their repo).

If step 2 says the app is missing, give the user this, filled in:

> Open https://appstoreconnect.apple.com/apps, click **+** > **New App**:
> Platforms **iOS**, Name **Note Box** (must be unique on the App Store; try a variant if
> taken), Primary Language **English (U.S.)**, Bundle ID **Note Box - com.janedoe.notebox**
> (registered in the previous step), SKU **notebox** (anything), User Access **Full Access**.
> Click Create.

Then run `apple_setup` again until every line is ✓. Apple refuses a new certificate when the
team already has the maximum: the user revokes an unused one at
https://developer.apple.com/account/resources/certificates/list.

Without Ruby here, fall back to the manual steps in `Docs/SETUP.md` (scripts/make_certificate.sh
with openssl, profile created by the first TestFlight run).

## 5. Secrets

With `set_secrets:true` they are set already. Otherwise the user adds them at
GitHub > repo > Settings > Secrets and variables > Actions, or with `gh secret set NAME`
(values on stdin). Required: `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_P8_BASE64`,
`DIST_CERT_P12_BASE64`, `DIST_CERT_PASSWORD`. Check with `gh secret list`.

Then tell the user to keep `signing/` safe (password manager or encrypted backup) or delete it:
the secrets hold copies.

## 6. Finish

1. Push the branch and open a pull request with the rename.
2. Offer, don't run: **Build & test** workflow (first compile), then **TestFlight**
   (`git tag v1.0.0 && git push origin v1.0.0` after merging). Explain macOS runner minutes
   cost money on private repos.
3. What the website still needs before App Review (API can't do it): App Privacy answers,
   age rating, price, and the review contact in `fastlane/metadata/review_information/`.
4. Summarize: name, bundle ID, what was created at Apple, which secrets are set, what's left.
