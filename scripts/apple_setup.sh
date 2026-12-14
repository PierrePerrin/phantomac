#!/usr/bin/env bash
# Onboarding, once per app, from any OS: registers the bundle ID, checks the App Store Connect
# app, creates an Apple Distribution certificate and the App Store profile, and (with
# --set-secrets) stores the GitHub secrets with gh. Run it again any time: it skips what exists.
#   scripts/apple_setup.sh
#   scripts/apple_setup.sh --set-secrets
#
# Needs: APP_TEAM_ID and your own APP_BUNDLE_ID in app.env, an App Store Connect API key
# (ASC_KEY_ID, ASC_ISSUER_ID, ASC_PRIVATE_KEY_PATH, see scripts/asc.sh), openssl, jq,
# and gh for --set-secrets. The certificate's private key stays in signing/ (git-ignored).
set -euo pipefail
source "$(dirname "$0")/env.sh"

SET_SECRETS=0
[[ "${1:-}" == "--set-secrets" ]] && SET_SECRETS=1

asc() { "${REPO_ROOT}/scripts/asc.sh" "$@"; }
command -v jq >/dev/null 2>&1 || { echo "jq is missing (brew install jq / apt install jq)." >&2; exit 3; }
[[ -n "${APP_TEAM_ID:-}" ]] || { echo "Set APP_TEAM_ID in app.env first." >&2; exit 1; }
[[ "${APP_BUNDLE_ID}" != com.example.* ]] || { echo "Set your own APP_BUNDLE_ID in app.env first." >&2; exit 1; }
if [[ -z "${ASC_PRIVATE_KEY_B64:-}" && -n "${ASC_PRIVATE_KEY_PATH:-}" ]]; then
  [[ -f "${ASC_PRIVATE_KEY_PATH}" ]] || { echo "ASC_PRIVATE_KEY_PATH ${ASC_PRIVATE_KEY_PATH} does not exist." >&2; exit 1; }
fi
report=()

# 1. Bundle ID
if [[ "$(asc bundle-ids list --identifier "${APP_BUNDLE_ID}" --output json | jq '.data | length')" != 0 ]]; then
  report+=("✓ Bundle ID ${APP_BUNDLE_ID} is registered")
else
  asc bundle-ids create --identifier "${APP_BUNDLE_ID}" --name "${APP_DISPLAY_NAME}" \
    --platform IOS --output table
  report+=("✓ Registered bundle ID ${APP_BUNDLE_ID}")
fi

# 2. App record: the API can't create one, so check and explain.
if app="$(scripts/appstore.sh app-id 2>/dev/null)"; then
  report+=("✓ App Store Connect app exists (${app})")
else
  report+=("✗ No App Store Connect app yet. Create it at https://appstoreconnect.apple.com/apps > + > New App:
    platform iOS, name \"${APP_DISPLAY_NAME}\", bundle ID ${APP_BUNDLE_ID}, any SKU. Then run this again.")
fi

# 3. Apple Distribution certificate, from a key that never leaves signing/.
mkdir -p signing
chmod 700 signing
certificate=""
if [[ -f signing/distribution.p12 && -f signing/distribution.pem ]]; then
  serial="$(openssl x509 -in signing/distribution.pem -noout -serial | cut -d= -f2)"
  certificate="$(asc certificates list --certificate-type DISTRIBUTION --output json \
    | jq -r --arg serial "${serial}" \
      '.data[] | select((.attributes.serialNumber | ascii_upcase) == ($serial | ascii_upcase)) | .id' \
    | head -n 1)"
  [[ -n "${certificate}" ]] || {
    echo "signing/distribution.p12 is not an active Apple Distribution certificate of this team." >&2
    echo "Delete signing/ and run again." >&2
    exit 1
  }
  report+=("✓ Using the certificate in signing/distribution.p12")
else
  openssl genrsa -out signing/distribution.key 2048 2>/dev/null
  chmod 600 signing/distribution.key
  openssl req -new -key signing/distribution.key -out signing/distribution.certSigningRequest \
    -subj "/CN=${APP_DISPLAY_NAME}"
  if ! asc certificates create --certificate-type DISTRIBUTION \
      --csr signing/distribution.certSigningRequest --output json > signing/certificate.json; then
    echo "Apple refused a new distribution certificate. Teams can hold only a few: revoke an unused" >&2
    echo "one at https://developer.apple.com/account/resources/certificates/list and run again." >&2
    exit 1
  fi
  certificate="$(jq -r '.data.id' signing/certificate.json)"
  jq -r '.data.attributes.certificateContent' signing/certificate.json | base64 --decode > signing/distribution.cer
  rm -f signing/certificate.json
  scripts/make_certificate.sh p12 signing/distribution.cer >/dev/null
  report+=("✓ Created an Apple Distribution certificate (signing/distribution.p12)")
fi

# 4. App Store provisioning profile for the bundle ID.
asc signing fetch --bundle-id "${APP_BUNDLE_ID}" --profile-type IOS_APP_STORE --create-missing \
  --output signing/profile --format json > signing/profile.json
if jq -e --arg id "${certificate}" '.certificateIds | index($id)' signing/profile.json >/dev/null; then
  report+=("✓ App Store profile ready ($(jq -r '.profileFile' signing/profile.json))")
else
  report+=("✗ The App Store profile for ${APP_BUNDLE_ID} doesn't include this certificate. Delete it at
    https://developer.apple.com/account/resources/profiles/list and run this again.")
fi

# 5. GitHub secrets
key_b64="${ASC_PRIVATE_KEY_B64:-}"
[[ -n "${key_b64}" || -z "${ASC_PRIVATE_KEY_PATH:-}" ]] || key_b64="$(base64 < "${ASC_PRIVATE_KEY_PATH}" | tr -d '\n')"
names=(ASC_KEY_ID ASC_ISSUER_ID ASC_PRIVATE_KEY_B64 DIST_CERT_P12_BASE64 DIST_CERT_PASSWORD)
if (( SET_SECRETS )); then
  [[ -n "${ASC_KEY_ID:-}" && -n "${ASC_ISSUER_ID:-}" && -n "${key_b64}" ]] || {
    echo "Set ASC_KEY_ID, ASC_ISSUER_ID and ASC_PRIVATE_KEY_PATH to store the API key secrets." >&2
    exit 1
  }
  printf '%s' "${ASC_KEY_ID}" | gh secret set ASC_KEY_ID
  printf '%s' "${ASC_ISSUER_ID}" | gh secret set ASC_ISSUER_ID
  printf '%s' "${key_b64}" | gh secret set ASC_PRIVATE_KEY_B64
  base64 < signing/distribution.p12 | tr -d '\n' | gh secret set DIST_CERT_P12_BASE64
  gh secret set DIST_CERT_PASSWORD < signing/distribution.p12.password
  report+=("✓ Set GitHub secrets: ${names[*]}")
else
  report+=("• GitHub secrets to set (run again with --set-secrets to let gh do it): ${names[*]}")
fi

echo
echo "== Apple setup"
printf '%s\n' "${report[@]}"
echo "Keep signing/ private (it is git-ignored). Delete it once the secrets are stored, or back it up."
