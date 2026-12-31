#!/bin/bash
# Builds dist/Bloodson-VERSION-linux-ARCH.tar.gz.
set -euo pipefail
cd "$(dirname "$0")/.."
BLOOD="${BLOOD:-$HOME/.blood/bin/blood}"
arch="$(uname -m)"
# Runs on any x86-64 processor since about 2009, not only on one like the build machine's.
[ "$arch" != x86_64 ] || export BLOOD_CPU=x86-64-v2
name="Bloodson-$(scripts/version.sh)-linux-$arch"
mkdir -p "dist/$name"
"$BLOOD" build main.blood --release --opt z --lto full -o "dist/$name/Bloodson"
cp assets/symbols/symbols.ttf assets/icon/bloodson.png linux/bloodson.desktop linux/install.sh LICENSE "dist/$name/"
cp assets/symbols/LICENSE "dist/$name/LICENSE-symbols"
tar -czf "dist/$name.tar.gz" -C dist "$name"
(cd dist && sha256sum "$name.tar.gz" > "$name.tar.gz.sha256")
echo "dist/$name.tar.gz"
