#!/bin/bash
# Installs the pinned Blood compiler into ~/.blood after checking its SHA-256.
set -euo pipefail
VERSION=0.0.30
case "$(uname -s)/$(uname -m)" in
  Darwin/arm64) target=macos-arm64 ext=tar.gz sha=302e8fa1c7cdf15822870f8c4577eb7fd1f4796f06beedba6f545f2ac55007ed ;;
  Linux/x86_64) target=linux-x86_64 ext=tar.gz sha=634709a5df3dcea0b6922ad6d48c426cfe92987f1457c4a13e678ab4915cf1ab ;;
  Linux/aarch64) target=linux-arm64 ext=tar.gz sha=db755c912a1de54152ba1cb7bebcc0cf7266356416df4f29e650df3bae96a387 ;;
  MINGW*/x86_64 | MSYS*/x86_64) target=windows-x86_64 ext=zip sha=cd2afe5aeeb4a63d72cf7800b27bb349a99b069ddbae7592852778dbf9fddbec ;;
  *) echo "No Blood compiler for $(uname -s) $(uname -m)." >&2; exit 1 ;;
esac
name="blood-$VERSION-$target.$ext"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
curl -fsSL --retry 3 "https://github.com/anomalyco/blood/releases/download/v$VERSION/$name" -o "$work/$name"
if command -v sha256sum > /dev/null; then got="$(sha256sum < "$work/$name")"; else got="$(shasum -a 256 < "$work/$name")"; fi
[ "${got%% *}" = "$sha" ] || { echo "$name has the wrong checksum." >&2; exit 1; }
mkdir "$work/out"
if [ "$ext" = zip ]; then
  # Git Bash has no unzip; the tar that comes with Windows reads zip files.
  /c/Windows/System32/tar.exe -xf "$(cygpath -w "$work/$name")" -C "$(cygpath -w "$work/out")"
else
  tar -xzf "$work/$name" -C "$work/out"
fi
# The archive holds the toolchain either at its top or in one folder.
root="$(dirname "$(find "$work/out" -maxdepth 3 -type f \( -name blood -o -name blood.exe \) | head -1)")"
[ "$ext" = tar.gz ] || root="$(dirname "$root")" # blood.exe lies in bin/, beside share/
dest="$HOME/.blood/toolchains/v$VERSION"
mkdir -p "$(dirname "$dest")" "$HOME/.blood/bin"
[ -e "$dest" ] || mv "$root" "$dest"
if [ "$ext" = zip ]; then
  # Links need extra rights on Windows; a small launcher does the same. Blood unpacks zip files with
  # the tar that comes with Windows, so that one goes first.
  printf '#!/bin/bash\nPATH="/c/Windows/System32:$PATH" exec "$HOME/.blood/toolchains/v%s/bin/blood.exe" "$@"\n' "$VERSION" > "$HOME/.blood/bin/blood"
  chmod +x "$HOME/.blood/bin/blood"
else
  ln -sfn "toolchains/v$VERSION" "$HOME/.blood/default"
  ln -sfn ../default/blood "$HOME/.blood/bin/blood"
fi
"$HOME/.blood/bin/blood" --version
