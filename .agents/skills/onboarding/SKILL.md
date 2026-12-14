---
name: onboarding
description: First-run setup of a fresh copy of the template, step by step for someone who may have nothing yet - tools, GitHub, Apple Account, Apple Developer Program, app name and bundle ID, App Store Connect API key, app record, certificate, provisioning profile, GitHub secrets, first build. Use when app.env still has com.example, or the user says set up, onboard, start, make it mine.
---

# Onboarding: from template to TestFlight

Goal: by the end, the user's copy has their app's name and bundle ID, and everything Apple
needs exists, so the TestFlight workflow can ship it. The user may already have some of it
(an Apple Developer account, an API key, even the app in App Store Connect) or none of it.

## How to run this

- **Every step starts with a question: "Do you already have X?"** Then follow the
  **Already have it** branch (find it, check it, reuse it) or the **Not yet** branch (create it,
  with the exact URL, button and value). Never assume either way; never redo what exists.
- Plain words. The user may never have shipped an app. One step at a time; wait for the answer.
- You do the repo and terminal work. Apple's and GitHub's websites are the user's part.
- Secrets (the .p8 key, passwords, .p12) never go in the chat or in a committed file.
- If a step is blocked (enrollment pending, no Ruby), say what can still be done now, do it,
  and tell the user exactly where to pick up later. Steps 1, 5 and 6 need no Apple membership.
- Don't start GitHub workflows without a yes (macOS minutes cost money on private repos).
- **Resuming**: run the checks in step 0 first; skip every step whose check already passes.

## 0. Where things stand

```sh
uname -s                                   # Darwin = a Mac; anything else is fine too
scripts/check_config.sh --release          # what in app.env is still the example
git remote -v                              # is this their own copy?
command -v git gh ruby bundle              # tools on this machine
gh auth status 2>/dev/null && gh secret list 2>/dev/null   # secrets already set
ls signing/ 2>/dev/null                    # certificate files from an earlier run
```

Tell the user in two or three lines what is done and what's left, then start at the first
step that isn't done.

## 1. Tools on this machine

Ask: "Do you have Git, the GitHub CLI and Ruby installed?" (Check with the command above.)

- **Already have them**: `gh auth status` must show them logged in; otherwise `gh auth login`.
  Ruby must be 3.4+ (`ruby -v`); then run `bundle install` once.
- **Not yet**:
  - macOS: `brew install git gh ruby` (Homebrew: https://brew.sh).
  - Linux / Codespaces: `sudo apt-get install -y git gh ruby-full` (or the distro's packages);
    Codespaces already has git and gh.
  - Windows: use WSL (`wsl --install`, then the Linux line) or Git Bash plus
    https://cli.github.com and https://rubyinstaller.org.
  - Without Ruby, everything still works except the automatic Apple setup (step 8): fall back
    to the manual route in `Docs/SETUP.md` there.

## 2. GitHub account and their own copy

Ask: "Do you have a GitHub account, and is this repository your own copy of Phantomac?"

- **Already have it**: `git remote -v` should point to their account, not the template.
- **Not yet**: account at https://github.com/signup. Then on the Phantomac page,
  **Use this template** > **Create a new repository**, pick a name; public gives free
  GitHub-hosted runner minutes, private bills macOS minutes. Clone it and continue there.

## 3. Apple Account

Ask: "Do you have an Apple Account (Apple ID), the one you use on an iPhone or for iCloud?"

- **Already have it**: it must have two-factor authentication on (it does if they use it on
  a recent iPhone). They can use it for development or create a separate one for their
  business.
- **Not yet**: https://account.apple.com > **Create Your Apple Account**. Turn on two-factor
  authentication (needs a phone number).

## 4. Apple Developer Program

Ask: "Are you a member of the Apple Developer Program (the paid one, 99 USD a year)?"

- **Already have it**: sign in at https://developer.apple.com/account. Under **Membership
  details**, it must say active. Note the **Team ID** (10 characters). If they belong to
  several teams (an employer's), ask which team publishes this app.
- **Not sure**: same page. If it only offers to enroll, they're not a member yet.
- **Not yet**: https://developer.apple.com/programs/enroll/
  - Individual: name on the App Store is their own name; needs ID verification in the Apple
    Developer app on an iPhone/iPad, or the web form. Usually approved in hours, up to 2 days.
  - Organization: needs a legal entity, a D-U-N-S number (free, can take a week or more) and a
    website; the store shows the company name.
  - While waiting: do steps 5 and 6 now, and offer the Build & test workflow (no Apple account
    needed to compile). Come back to step 7 once the welcome email arrives.

Before continuing, they should sign in once at https://appstoreconnect.apple.com and
https://developer.apple.com/account and accept any agreement banner: Apple refuses API calls
until the latest Program License Agreement is accepted (by the Account Holder).

## 5. Name and bundle ID

Ask: "Does this app already exist in App Store Connect, or did you already register a bundle
ID for it?"

- **Already have it**: use exactly that bundle ID (App Store Connect > the app > App
  Information > Bundle ID). Take the name from there too.
- **Not yet**: agree on, with a suggestion for each:
  1. **Home Screen name** (max 30 characters), e.g. "Note Box".
  2. **Code name** for the Xcode target: PascalCase, no spaces ("NoteBox").
  3. **Bundle ID**: reverse domain they own, or `com.<their name>.<app>`, lowercase, e.g.
     `com.janedoe.notebox`. It can never change once the app is on the App Store.
  4. **Languages** beyond English (French is included; add or remove with the localize skill).

## 6. Make the copy theirs

```sh
scripts/rename_app.sh NoteBox --display-name "Note Box" --bundle-id com.janedoe.notebox --team-id ABCDE12345
```

Leave out `--team-id` if step 4 is still pending. Then update `fastlane/metadata/*/name.txt`
(App Store name, unique on the store, can differ from the Home Screen name) and replace the
sample description and `copyright.txt`. The README and LICENSE still describe Phantomac: offer
to replace the README with a short one about their app (keep the commands they'll use), and
ask whose name goes in `LICENSE` (or whether they want another license, or none for a closed
app). Then:

```sh
scripts/lint.sh
git switch -c setup/onboarding && git add -A && git commit -m "chore: make the template NoteBox"
```

## 7. App Store Connect API key

Ask: "Do you already have an App Store Connect API key (a .p8 file) with App Manager or Admin
access?"

- **Already have it**: they need the **.p8 file** (Apple lets you download it only once), its
  **Key ID** and the **Issuer ID**, all at https://appstoreconnect.apple.com/access/integrations/api.
  Lost the .p8? Revoke that key there and create a new one (Not yet branch).
- **Not yet**: at https://appstoreconnect.apple.com/access/integrations/api > **Team Keys**.
  The first time, the Account Holder clicks **Request Access** and accepts. Then **+**, name
  "CI", access **App Manager**, **Generate**, **Download** the .p8. Only the Account Holder or
  an Admin can do this.

Have them save the .p8 outside the repo, or in `signing/` (git-ignored), and tell you the Key
ID, the Issuer ID and the file's path. Not its contents.

## 8. Bundle ID, app record, certificate and profile (automatic)

```sh
ASC_KEY_ID=XXXXXXXXXX ASC_ISSUER_ID=xxxxxxxx-... ASC_KEY_PATH=/path/AuthKey_XXXXXXXXXX.p8 \
  bundle exec fastlane apple_setup
```

It reuses whatever exists and reports one line per item. Safe to run again after each fix.
Before running, ask the two questions below; they change what it should do.

**Ask: "Do you already have an Apple Distribution certificate, as a .p12 file with its
password?"** (Most people without a Mac don't.)

- **Already have it**: copy it to `signing/distribution.p12`, put its password in
  `signing/distribution.p12.password`, and the certificate as PEM in `signing/distribution.pem`
  (`openssl pkcs12 -in signing/distribution.p12 -clcerts -nokeys -out signing/distribution.pem`,
  add `-legacy` if OpenSSL 3 refuses). `apple_setup` then reuses it.
- **Not yet / only on another Mac's keychain**: let `apple_setup` create one. Apple allows only
  a few per team: if it refuses, the user revokes an unused one at
  https://developer.apple.com/account/resources/certificates/list (only if nothing else uses it).

**Ask: "Do you use fastlane match already (certificates in a private git repo)?"**

- **Yes**: set `SIGNING_MODE=match` in `app.env`, follow the match part of `Docs/SETUP.md`
  (step 5b); `apple_setup` then only does the bundle ID and app check.
- **No**: keep `SIGNING_MODE=api`.

Then read its report line by line:

- **Bundle ID**: registered or created. Nothing for the user to do.
- **App record** (the API can't create it). If it says "No App Store Connect app yet", give
  the user this, filled in:
  > Open https://appstoreconnect.apple.com/apps, click **+** > **New App**: Platforms **iOS**,
  > Name **Note Box** (unique on the store; try a variant if taken), Primary Language
  > **English (U.S.)**, Bundle ID **com.janedoe.notebox** (in the list now), SKU **notebox**
  > (anything), User Access **Full Access**. Click **Create**.

  Then run `apple_setup` again.
- **Certificate** and **App Store profile**: created or reused.

## 9. GitHub secrets

Ask: "Shall I store the secrets in your GitHub repository with the GitHub CLI?"

- **Yes** (gh logged in, step 1): `bundle exec fastlane apple_setup set_secrets:true` (same
  variables as step 8). Check with `gh secret list`.
- **No / no gh**: they add each at GitHub > the repo > **Settings** > **Secrets and
  variables** > **Actions** > **New repository secret**: `ASC_KEY_ID`, `ASC_ISSUER_ID`,
  `ASC_KEY_P8_BASE64` (`base64 < AuthKey.p8 | tr -d '\n'`), `DIST_CERT_P12_BASE64`
  (`base64 < signing/distribution.p12 | tr -d '\n'`), `DIST_CERT_PASSWORD` (contents of
  `signing/distribution.p12.password`). Give them the commands; they paste the output.

Then: keep `signing/` safe (password manager or encrypted backup) or delete it. The secrets
hold copies, and a new certificate can always be made.

## 10. First build

1. Push the branch, open a pull request with the rename, and merge it when they're happy.
2. Offer, don't run: **Build & test** workflow (first compile, a few macOS minutes), then
   **TestFlight** (`git tag v1.0.0 && git push origin v1.0.0` on `main`).
3. Ask: "Do you have the TestFlight app on your iPhone?" If not: install TestFlight from the
   App Store. Once the build is processed (5 to 30 minutes), App Store Connect > the app >
   **TestFlight** > **Internal Testing** > add themselves; the invite arrives by email.

## 11. Before the first App Review

Only the website can do these. Ask which are done, then list the rest with links:

- **App Privacy** (App Store Connect > the app > App Privacy): the template collects nothing,
  so "Data Not Collected" until they add analytics or accounts.
- **Age rating**, **Price** (Pricing and Availability), **Category** (App Information).
- **Review contact**: fill `fastlane/metadata/review_information/`, remove the `TODO`s.
- **Privacy policy URL** and **support URL** in `fastlane/metadata/<locale>/`.
- **Paid apps or in-app purchases** only: the Paid Apps Agreement, tax and bank info in
  **Business**.

## Finish

Summarize: app name and bundle ID, what exists at Apple, which secrets are set, what's left
and where to pick up (the next unchecked step above).
