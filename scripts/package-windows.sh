#!/bin/bash
# Builds dist/Bloodson-VERSION-windows-x86_64.zip. Runs in Git Bash.
set -euo pipefail
cd "$(dirname "$0")/.."
BLOOD="${BLOOD:-$HOME/.blood/bin/blood}"
export BLOOD_CPU=x86-64-v2
name="Bloodson-$(scripts/version.sh)-windows-x86_64"
mkdir -p "dist/$name"
"$BLOOD" build main.blood --release -o "dist/$name/Bloodson.exe"
cp assets/symbols/symbols.ttf LICENSE "dist/$name/"
cp assets/symbols/LICENSE "dist/$name/LICENSE-symbols"
# The tar that comes with Windows writes zip files; the one in Git Bash does not.
(cd dist && /c/Windows/System32/tar.exe -a -cf "$name.zip" "$name" && sha256sum "$name.zip" > "$name.zip.sha256")
echo "dist/$name.zip"
