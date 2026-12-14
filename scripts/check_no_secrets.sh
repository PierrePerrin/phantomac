#!/usr/bin/env bash
# Fails when a private key, certificate or credential file is tracked in git.
# Signing keys and API keys belong in GitHub secrets (Docs/SETUP.md), never in the repo.
set -euo pipefail
cd "$(git -C "$(dirname "${BASH_SOURCE[0]}")" rev-parse --show-toplevel)"

found=0

files="$(git ls-files | grep -E '\.(p8|p12|cer|mobileprovision|certSigningRequest)$|(^|/)\.env(\.|$)|Secrets\.swift$|(^|/)api_key\.json$' || true)"
if [[ -n "${files}" ]]; then
  echo "❌ Credential files are tracked in git:"
  echo "${files}"
  found=1
fi

keys="$(git grep -I -l -E -e '-----BEGIN ((RSA|EC|DSA|OPENSSH|ENCRYPTED) )?PRIVATE KEY-----' -- ':(exclude)Docs/*' || true)"
if [[ -n "${keys}" ]]; then
  echo "❌ Private key blocks in tracked files:"
  echo "${keys}"
  found=1
fi

tokens="$(git grep -I -n -E -e '(ghp_|github_pat_)[A-Za-z0-9_]{20,}' -e 'AKIA[0-9A-Z]{16}' -- ':(exclude)Docs/*' || true)"
if [[ -n "${tokens}" ]]; then
  echo "❌ Access tokens in tracked files:"
  echo "${tokens}"
  found=1
fi

if (( found )); then
  echo "Remove them, rotate the credentials, and store them as GitHub secrets instead."
  exit 1
fi
echo "✅ No credentials tracked in git."
