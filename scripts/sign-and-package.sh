#!/bin/bash
# Packages with the release certificate, on a CI runner only: it changes the keychain search list. Needs SIGN_P12 (base64) and SIGN_P12_PASSWORD. With NOTARY_P8 (base64), NOTARY_KEY_ID and NOTARY_ISSUER, Apple notarizes it.
set -euo pipefail
[ "${CI:-}" = true ] || { echo "For CI runners only." >&2; exit 1; }
cd "$(dirname "$0")/.."
kc="$RUNNER_TEMP/sign.keychain-db"
pw="$(openssl rand -hex 16)"
trap 'security delete-keychain "$kc" || true; rm -f "$RUNNER_TEMP/sign.p12" "$RUNNER_TEMP/notary.p8"' EXIT
security create-keychain -p "$pw" "$kc"
security set-keychain-settings "$kc"
security unlock-keychain -p "$pw" "$kc"
# codesign on the runner only finds identities in the search list.
security list-keychains -d user -s "$kc" login.keychain-db
printf '%s' "$SIGN_P12" | base64 -D > "$RUNNER_TEMP/sign.p12"
security import "$RUNNER_TEMP/sign.p12" -k "$kc" -P "$SIGN_P12_PASSWORD" -T /usr/bin/codesign
security set-key-partition-list -S apple-tool:,apple:,codesign: -s -k "$pw" "$kc" > /dev/null
# The certificate in SIGN_P12 decides who signs. The updater accepts the project's own one and the team's Developer ID.
identity="$(security find-identity -p codesigning "$kc" | sed -n 's/^ *1) \([0-9A-F]\{40\}\) .*/\1/p' | head -1)"
[ -n "$identity" ] || { echo "SIGN_P12 holds no signing certificate." >&2; exit 1; }
signer="$(sed -n 's/.*SIGNER: str = "\(.*\)"/\1/p' update.blood)"
team="$(sed -n 's/.*TEAM: str = "\(.*\)"/\1/p' update.blood)"
if [ -n "${NOTARY_P8:-}" ]; then
  printf '%s' "$NOTARY_P8" | base64 -D > "$RUNNER_TEMP/notary.p8"
  export NOTARY_KEY="$RUNNER_TEMP/notary.p8"
fi
SIGN_IDENTITY="$identity" SIGN_KEYCHAIN="$kc" scripts/package.sh
apple="anchor apple generic and certificate 1[field.1.2.840.113635.100.6.2.6] exists and certificate leaf[field.1.2.840.113635.100.6.1.13] exists and certificate leaf[subject.OU] = \"$team\""
codesign --verify --strict -R="identifier \"app.bloodson\" and (certificate leaf = H\"$signer\" or ($apple))" dist/Bloodson.app
