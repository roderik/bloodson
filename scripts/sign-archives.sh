#!/bin/bash
# Signs the Linux and Windows archives in dist, for the updater. Needs SIGN_UPDATE, an ed25519 key in PEM.
# The signature covers the version, the file name and the checksum, so no file can pass for another.
set -euo pipefail
cd "$(dirname "$0")/../dist"
version="$1"
# The openssl of macOS cannot make this kind of signature.
openssl="$(brew --prefix openssl@3 2>/dev/null || true)/bin/openssl"
[ -x "$openssl" ] || openssl=openssl
key="$(mktemp)"
trap 'rm -f "$key" "$key.msg"' EXIT
printf '%s\n' "$SIGN_UPDATE" > "$key"
for f in *-linux-*.tar.gz *-windows-*.zip; do
  printf 'bloodson %s %s %s' "$version" "$f" "$("$openssl" dgst -sha256 -r "$f" | cut -d' ' -f1)" > "$key.msg"
  "$openssl" pkeyutl -sign -rawin -inkey "$key" -in "$key.msg" | xxd -p -c 256 > "$f.sig"
done
