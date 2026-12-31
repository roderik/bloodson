#!/bin/bash
# Points the Homebrew cask at the release VERSION, whose archive is in dist.
set -euo pipefail
cd "$(dirname "$0")/.."
version="$1"
sum="$(shasum -a 256 "dist/Bloodson-$version-macos-arm64.zip" | cut -d' ' -f1)"
sed -i.bak -e "s/^  version \".*\"/  version \"$version\"/" -e "s/^  sha256 \".*\"/  sha256 \"$sum\"/" Casks/bloodson.rb
rm Casks/bloodson.rb.bak
grep -q "$sum" Casks/bloodson.rb
