#!/bin/bash
# Builds dist/Bloodson-VERSION-windows-x86_64.zip. Runs in Git Bash.
set -euo pipefail
cd "$(dirname "$0")/.."
BLOOD="${BLOOD:-$HOME/.blood/bin/blood}"
export BLOOD_CPU=x86-64-v2
name="Bloodson-$(scripts/version.sh)-windows-x86_64"
mkdir -p "dist/$name"
# --opt z without --lto full: full LTO on Windows x86-64-v2 drops compiler-rt f16 libcalls (__truncsfhf2/__extendhfsf2).
"$BLOOD" build main.blood --release --opt z -o "dist/$name/Bloodson.exe"
cp assets/symbols/symbols.ttf LICENSE "dist/$name/"
cp assets/symbols/LICENSE "dist/$name/LICENSE-symbols"
# The Microsoft C++ runtime, which not every Windows has. `-find` prints one path per version.
vswhere="/c/Program Files (x86)/Microsoft Visual Studio/Installer/vswhere.exe"
for dll in vcruntime140.dll vcruntime140_1.dll; do
  from="$("$vswhere" -latest -products '*' -find "VC/Redist/MSVC/*/x64/Microsoft.VC*.CRT/$dll" | tr -d '\r' | sort -V | tail -1)"
  cp "$(cygpath -u "$from")" "dist/$name/"
done
# The tar that comes with Windows writes zip files; the one in Git Bash does not.
(cd dist && /c/Windows/System32/tar.exe -a -cf "$name.zip" "$name" && sha256sum "$name.zip" > "$name.zip.sha256")
echo "dist/$name.zip"
