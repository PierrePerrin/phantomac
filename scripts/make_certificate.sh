#!/usr/bin/env bash
# Makes an Apple Distribution certificate without a Mac (needs only openssl), for SIGNING_MODE=api.
#
#   scripts/make_certificate.sh request "Your Name" you@example.com
#       1. writes signing/distribution.key (keep it secret) and signing/distribution.certSigningRequest
#       2. upload the .certSigningRequest at developer.apple.com > Certificates > + > Apple Distribution
#       3. download the certificate (distribution.cer) into signing/
#   scripts/make_certificate.sh p12 signing/distribution.cer
#       4. writes signing/distribution.p12 with a new random password (also saved in
#          signing/distribution.p12.password) and prints the two GitHub secrets to set
#          (DIST_CERT_P12_BASE64, DIST_CERT_PASSWORD)
#
# `bundle exec fastlane apple_setup` does steps 1 to 4 through the App Store Connect API.
#
# signing/ is git-ignored. Delete it once the secrets are stored (or keep it somewhere safe).
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p signing
chmod 700 signing

case "${1:-}" in
  request)
    name="${2:?Give your name, as in your Apple Developer account}"
    email="${3:?Give your Apple Developer account email}"
    openssl genrsa -out signing/distribution.key 2048
    chmod 600 signing/distribution.key
    openssl req -new -key signing/distribution.key \
      -out signing/distribution.certSigningRequest \
      -subj "/emailAddress=${email}/CN=${name}/C=US"
    echo "Upload signing/distribution.certSigningRequest at"
    echo "https://developer.apple.com/account/resources/certificates/add (Apple Distribution),"
    echo "download the .cer into signing/, then run: scripts/make_certificate.sh p12 signing/distribution.cer"
    ;;
  p12)
    cer="${2:?Give the path of the .cer downloaded from developer.apple.com}"
    [[ -f signing/distribution.key ]] || { echo "signing/distribution.key is missing: run 'request' first." >&2; exit 1; }
    openssl x509 -inform DER -in "${cer}" -out signing/distribution.pem 2>/dev/null \
      || cp "${cer}" signing/distribution.pem
    password="$(openssl rand -base64 24 | tr -d '/+=')"
    # Legacy encryption: the macOS keychain on CI can't read OpenSSL 3's default .p12 format.
    legacy=()
    openssl pkcs12 -help 2>&1 | grep -q -- '-legacy' && legacy=(-legacy)
    openssl pkcs12 -export ${legacy[@]+"${legacy[@]}"} \
      -inkey signing/distribution.key -in signing/distribution.pem \
      -out signing/distribution.p12 -passout "pass:${password}"
    chmod 600 signing/distribution.p12
    printf '%s' "${password}" > signing/distribution.p12.password
    chmod 600 signing/distribution.p12.password
    echo "Created signing/distribution.p12. Store it as GitHub secrets:"
    echo
    echo "  base64 < signing/distribution.p12 | tr -d '\n' | gh secret set DIST_CERT_P12_BASE64"
    echo "  gh secret set DIST_CERT_PASSWORD < signing/distribution.p12.password"
    echo
    echo "(or paste them in GitHub > Settings > Secrets and variables > Actions)."
    ;;
  *)
    sed -n '2,13p' "$0"
    exit 2
    ;;
esac
