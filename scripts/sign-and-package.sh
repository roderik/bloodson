#!/bin/bash
# Packages with the release certificate, on a CI runner. Needs SIGN_P12 (base64) and SIGN_P12_PASSWORD.
set -euo pipefail
cd "$(dirname "$0")/.."
kc="$RUNNER_TEMP/sign.keychain-db"
pw="$(openssl rand -hex 16)"
trap 'security delete-keychain "$kc" || true; rm -f "$RUNNER_TEMP/sign.p12"' EXIT
security create-keychain -p "$pw" "$kc"
security unlock-keychain -p "$pw" "$kc"
printf '%s' "$SIGN_P12" | base64 -D > "$RUNNER_TEMP/sign.p12"
security import "$RUNNER_TEMP/sign.p12" -k "$kc" -P "$SIGN_P12_PASSWORD" -T /usr/bin/codesign
security set-key-partition-list -S apple-tool:,apple:,codesign: -s -k "$pw" "$kc" > /dev/null
signer="$(sed -n 's/.*SIGNER: str = "\(.*\)"/\1/p' update.blood)"
SIGN_IDENTITY="$signer" SIGN_KEYCHAIN="$kc" scripts/package.sh
codesign --verify --strict -R="identifier \"app.bloodson\" and certificate leaf = H\"$signer\"" dist/Bloodson.app
