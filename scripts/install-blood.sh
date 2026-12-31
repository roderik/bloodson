#!/bin/bash
# Installs the pinned Blood compiler into ~/.blood after checking its SHA-256.
set -euo pipefail
VERSION=0.0.28
SHA=67037f4b13d6e8eacfd9f320dac2a02f9f6fe393263bed06d02ba281db2d9ee1
name="blood-$VERSION-macos-arm64.tar.gz"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
curl -fsSL --retry 3 "https://github.com/anomalyco/blood/releases/download/v$VERSION/$name" -o "$work/$name"
echo "$SHA  $work/$name" | shasum -a 256 -c -
mkdir "$work/out"
tar -xzf "$work/$name" -C "$work/out"
# The archive holds the toolchain either at its top or in one folder.
root="$(dirname "$(find "$work/out" -maxdepth 3 -type f -name blood -perm +111 | head -1)")"
dest="$HOME/.blood/toolchains/v$VERSION"
mkdir -p "$(dirname "$dest")" "$HOME/.blood/bin"
[ -e "$dest" ] || mv "$root" "$dest"
ln -sfn "toolchains/v$VERSION" "$HOME/.blood/default"
ln -sfn ../default/blood "$HOME/.blood/bin/blood"
"$HOME/.blood/bin/blood" --version
